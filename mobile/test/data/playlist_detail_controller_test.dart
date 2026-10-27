import 'dart:async';
import 'dart:convert';

import 'package:app/core/api/api_client.dart';
import 'package:app/core/api/api_exception.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:app/data/auth_controller.dart';
import 'package:app/data/auth_session.dart';
import 'package:app/data/playlist_detail_controller.dart';
import 'package:app/data/token_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_backend.dart';
import '../helpers/memory_token_store.dart';
import '../helpers/pump_app.dart';

// One playlist for the editor (mini phase 5.9): the playlist and its people load together
// when the page asks, *Try again* loads them again, a new login starts again, and the data is
// dropped when the page is closed.

const _alice = AuthSession(accessToken: 'access-1', refreshToken: 'refresh-1');
const _seed = 'bc1cc07a-3f31-418b-8019-ea0094138a6c';

class _App {
  _App(this.container, this.backend);

  final ProviderContainer container;
  final FakeAuthBackend backend;

  AsyncValue<PlaylistDetail> detail([String id = _seed]) =>
      container.read(playlistDetailProvider(id));

  Future<void> loaded([String id = _seed]) async {
    final giveUp = DateTime.now().add(const Duration(seconds: 3));
    while (detail(id).isLoading && DateTime.now().isBefore(giveUp)) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    await pumpEventQueue();
  }
}

Future<_App> _start({FakeAuthBackend? backend}) async {
  final fake = backend ?? FakeAuthBackend();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(await fakePreferences()),
      clientInfoProvider.overrideWithValue(fakeClientInfo),
      httpClientAdapterProvider.overrideWithValue(fake.adapter),
      tokenStoreProvider.overrideWithValue(MemoryTokenStore(_alice)),
    ],
  );
  addTearDown(container.dispose);
  await container.read(authControllerProvider.future);
  return _App(container, fake);
}

Future<ResponseBody> _serverIsOff(RequestOptions options) async {
  throw DioException.connectionError(
    requestOptions: options,
    reason: 'The server is off (a fake, for the test).',
  );
}

void main() {
  group('loading', () {
    test('nothing is asked until a page reads the playlist', () async {
      final app = await _start();

      expect(app.backend.playlistDetailCalls, 0);
      expect(app.backend.playlistMembersCalls, 0);
    });

    test('the playlist and its people load together', () async {
      final app = await _start();
      app.container.listen(playlistDetailProvider(_seed), (_, _) {});

      expect(app.detail().isLoading, isTrue);
      await app.loaded();

      expect(app.backend.playlistDetailCalls, 1);
      expect(app.backend.playlistMembersCalls, 1);
      expect(app.detail().value?.playlist.title, 'Late Night Coding Radio');
      expect(app.detail().value?.playlist.tracks, hasLength(3));
      expect(app.detail().value?.members.map((m) => m.name), [
        'Bob Dylan',
        'Alice Wonder',
      ]);
    });

    test('the calls carry the token of the login', () async {
      final app = await _start();
      app.container.listen(playlistDetailProvider(_seed), (_, _) {});
      await app.loaded();

      expect(
        app.backend.log,
        contains('GET playlists/$_seed/ Bearer access-1'),
      );
      expect(
        app.backend.log,
        contains('GET playlists/$_seed/members/ Bearer access-1'),
      );
    });

    test('two playlists are two separate states', () async {
      final backend = FakeAuthBackend()
        ..playlists = [
          samplePlaylist(),
          samplePlaylist(id: 'p2', title: 'Second', tracks: [], members: 1),
        ];
      final app = await _start(backend: backend);
      app.container.listen(playlistDetailProvider(_seed), (_, _) {});
      app.container.listen(playlistDetailProvider('p2'), (_, _) {});
      await app.loaded();
      await app.loaded('p2');

      expect(app.detail().value?.playlist.title, 'Late Night Coding Radio');
      expect(app.detail('p2').value?.playlist.title, 'Second');
      expect(app.detail('p2').value?.members.single.name, 'Bob Dylan');
    });

    test(
      'the data is dropped when nobody watches it: the next page asks again',
      () async {
        final app = await _start();
        final subscription = app.container.listen(
          playlistDetailProvider(_seed),
          (_, _) {},
        );
        await app.loaded();
        subscription.close();
        await pumpEventQueue();

        app.container.listen(playlistDetailProvider(_seed), (_, _) {});
        await app.loaded();

        expect(app.backend.playlistDetailCalls, 2);
        expect(app.backend.playlistMembersCalls, 2);
      },
    );
  });

  group('a problem', () {
    test(
      'a playlist that is not there (404): an ApiException, notFound',
      () async {
        final app = await _start();
        app.container.listen(playlistDetailProvider('nope'), (_, _) {});
        await app.loaded('nope');

        expect(
          app.detail('nope').error,
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.notFound,
          ),
        );
      },
    );

    test(
      'the call of the playlist fails: the whole state is the problem',
      () async {
        final backend = FakeAuthBackend()..playlistDetailAnswer = _serverIsOff;
        final app = await _start(backend: backend);
        app.container.listen(playlistDetailProvider(_seed), (_, _) {});
        await app.loaded();

        expect(
          app.detail().error,
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.noNetwork,
          ),
        );
      },
    );

    test(
      'the call of the people fails: the whole state is the problem too',
      () async {
        final backend = FakeAuthBackend()..playlistMembersAnswer = _serverIsOff;
        final app = await _start(backend: backend);
        app.container.listen(playlistDetailProvider(_seed), (_, _) {});
        await app.loaded();

        expect(app.detail().hasError, isTrue);
        expect(app.detail().error, isA<ApiException>());
      },
    );

    test('a login that is dead (401) says so', () async {
      final app = await _start();
      app.backend
        ..validAccess = 'other-access'
        ..validRefresh = 'other-refresh';
      app.container.listen(playlistDetailProvider(_seed), (_, _) {});
      await app.loaded();

      expect(
        app.detail().error,
        isA<ApiException>().having(
          (e) => e.kind,
          'kind',
          ApiErrorKind.unauthorized,
        ),
      );
    });
  });

  group('reload (Try again)', () {
    test(
      'after a problem both calls are made again and the playlist comes',
      () async {
        var serverIsBack = false;
        final backend = FakeAuthBackend()
          ..playlistDetailAnswer = (options) async {
            if (!serverIsBack) return _serverIsOff(options);
            return jsonAnswer(jsonEncode(samplePlaylist(title: 'Back')), 200);
          };
        final app = await _start(backend: backend);
        app.container.listen(playlistDetailProvider(_seed), (_, _) {});
        await app.loaded();
        expect(app.detail().hasError, isTrue);

        serverIsBack = true;
        final reloading = app.container
            .read(playlistDetailProvider(_seed).notifier)
            .reload();
        // While it works the state is `loading` (the page shows the spinner).
        expect(app.detail().isLoading, isTrue);
        await reloading;

        expect(app.detail().value?.playlist.title, 'Back');
        expect(app.backend.playlistDetailCalls, 2);
      },
    );

    test('a reload shows what changed in the backend', () async {
      final app = await _start();
      app.container.listen(playlistDetailProvider(_seed), (_, _) {});
      await app.loaded();
      app.backend.playlists = [samplePlaylist(title: 'Renamed')];

      await app.container.read(playlistDetailProvider(_seed).notifier).reload();

      expect(app.detail().value?.playlist.title, 'Renamed');
    });

    test('a second problem is a problem again', () async {
      final backend = FakeAuthBackend()..playlistDetailAnswer = _serverIsOff;
      final app = await _start(backend: backend);
      app.container.listen(playlistDetailProvider(_seed), (_, _) {});
      await app.loaded();

      await app.container.read(playlistDetailProvider(_seed).notifier).reload();

      expect(app.detail().hasError, isTrue);
    });

    test(
      'a user who logs out while it works does not break anything',
      () async {
        final answer = Completer<void>();
        final backend = FakeAuthBackend()
          ..playlistDetailAnswer = (options) async {
            await answer.future;
            return jsonAnswer(jsonEncode(samplePlaylist()), 200);
          };
        final app = await _start(backend: backend);
        app.container.listen(playlistDetailProvider(_seed), (_, _) {});
        final reloading = app.container
            .read(playlistDetailProvider(_seed).notifier)
            .reload();

        await app.container.read(authControllerProvider.notifier).signOut();
        await pumpEventQueue();
        answer.complete();
        await reloading;
        await pumpEventQueue();

        // The test fails by itself if an error came out of nowhere.
        expect(app.detail().isLoading, isFalse);
      },
    );
  });

  group('a new login', () {
    const bob = AuthSession(accessToken: 'access-9', refreshToken: 'refresh-9');

    test(
      'a log out and a log in as another user load the playlist again',
      () async {
        final app = await _start();
        app.container.listen(playlistDetailProvider(_seed), (_, _) {});
        await app.loaded();

        await app.container.read(authControllerProvider.notifier).signOut();
        await pumpEventQueue();
        app.backend
          ..playlists = [samplePlaylist(title: 'Of Bob')]
          ..validAccess = 'access-9'
          ..validRefresh = 'refresh-9';
        await app.container.read(authControllerProvider.notifier).signIn(bob);
        await pumpEventQueue();
        await app.loaded();

        expect(app.detail().value?.playlist.title, 'Of Bob');
        expect(
          app.backend.log,
          contains('GET playlists/$_seed/ Bearer access-9'),
        );
      },
    );

    test('a reload answer that comes after another user logged in is not put in the '
        'data of that user', () async {
      final late = Completer<void>();
      var calls = 0;
      final backend = FakeAuthBackend()
        ..playlistDetailAnswer = (options) async {
          calls++;
          if (calls == 2) {
            await late.future;
            return jsonAnswer(
              jsonEncode(samplePlaylist(title: 'Late, of the first user')),
              200,
            );
          }
          return jsonAnswer(
            jsonEncode(samplePlaylist(title: 'Call number $calls')),
            200,
          );
        };
      final app = await _start(backend: backend);
      app.container.listen(playlistDetailProvider(_seed), (_, _) {});
      await app.loaded();

      final reloading = app.container
          .read(playlistDetailProvider(_seed).notifier)
          .reload();
      await pumpEventQueue();
      await app.container.read(authControllerProvider.notifier).signOut();
      await pumpEventQueue();
      app.backend
        ..validAccess = 'access-9'
        ..validRefresh = 'refresh-9';
      await app.container.read(authControllerProvider.notifier).signIn(bob);
      await pumpEventQueue();
      await app.loaded();
      final second = app.detail().value?.playlist.title;
      expect(second, startsWith('Call number'));

      late.complete();
      await reloading;
      await pumpEventQueue();

      expect(app.detail().value?.playlist.title, second);
    });
  });
}
