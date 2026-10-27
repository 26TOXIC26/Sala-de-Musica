import 'dart:async';
import 'dart:convert';

import 'package:app/core/api/api_client.dart';
import 'package:app/core/api/api_exception.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:app/data/auth_controller.dart';
import 'package:app/data/auth_session.dart';
import 'package:app/data/playlist.dart';
import 'package:app/data/playlists_controller.dart';
import 'package:app/data/token_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_backend.dart';
import '../helpers/memory_token_store.dart';
import '../helpers/pump_app.dart';

// The playlists of the user (mini phase 5.6): they load when the Playlists tab asks for
// them, they stay in memory, *Try again* loads them again, and a new login starts again
// from nothing.

const _alice = AuthSession(accessToken: 'access-1', refreshToken: 'refresh-1');

class _App {
  _App(this.container, this.backend);

  final ProviderContainer container;
  final FakeAuthBackend backend;

  AsyncValue<List<Playlist>> get playlists => container.read(playlistsProvider);

  Future<void> loaded() async {
    final giveUp = DateTime.now().add(const Duration(seconds: 3));
    while (playlists.isLoading && DateTime.now().isBefore(giveUp)) {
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
    test('nothing is asked until a page reads the playlists', () async {
      final app = await _start();

      expect(app.backend.playlistsCalls, 0);
    });

    test('the playlists load', () async {
      final app = await _start();
      app.container.read(playlistsProvider);

      expect(app.playlists.isLoading, isTrue);
      await app.loaded();

      expect(app.backend.playlistsCalls, 1);
      expect(app.playlists.value?.single.title, 'Late Night Coding Radio');
      expect(app.playlists.value?.single.tracks, hasLength(3));
    });

    test('the call carries the token of the login', () async {
      final app = await _start();
      app.container.read(playlistsProvider);
      await app.loaded();

      expect(app.backend.log, contains('GET playlists/ Bearer access-1'));
    });

    test('the playlists stay in memory: reading them again does not call the '
        'backend again', () async {
      final app = await _start();
      app.container.read(playlistsProvider);
      await app.loaded();

      app.container.read(playlistsProvider);
      app.container.read(playlistsProvider);
      await pumpEventQueue();

      expect(app.backend.playlistsCalls, 1);
    });
  });

  group('a problem', () {
    test('the call fails: an ApiException is the state', () async {
      final backend = FakeAuthBackend()..playlistsAnswer = _serverIsOff;
      final app = await _start(backend: backend);

      app.container.read(playlistsProvider);
      await app.loaded();

      expect(
        app.playlists.error,
        isA<ApiException>().having(
          (e) => e.kind,
          'kind',
          ApiErrorKind.noNetwork,
        ),
      );
    });

    test('a login that is dead (401) says so', () async {
      final app = await _start();
      app.backend
        ..validAccess = 'other-access'
        ..validRefresh = 'other-refresh';

      app.container.read(playlistsProvider);
      await app.loaded();

      expect(
        app.playlists.error,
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
      'after a problem the call is made again and the playlists come',
      () async {
        var serverIsBack = false;
        final backend = FakeAuthBackend()
          ..playlistsAnswer = (options) async {
            if (!serverIsBack) return _serverIsOff(options);
            return jsonAnswer(jsonEncode([samplePlaylist(title: 'Back')]), 200);
          };
        final app = await _start(backend: backend);
        app.container.read(playlistsProvider);
        await app.loaded();
        expect(app.playlists.hasError, isTrue);

        serverIsBack = true;
        final reloading = app.container
            .read(playlistsProvider.notifier)
            .reload();
        // While it works the state is `loading` (the page shows the spinner).
        expect(app.playlists.isLoading, isTrue);
        await reloading;

        expect(app.playlists.value?.single.title, 'Back');
        expect(app.backend.playlistsCalls, 2);
      },
    );

    test('a second problem is a problem again', () async {
      final backend = FakeAuthBackend()..playlistsAnswer = _serverIsOff;
      final app = await _start(backend: backend);
      app.container.read(playlistsProvider);
      await app.loaded();

      await app.container.read(playlistsProvider.notifier).reload();

      expect(app.playlists.hasError, isTrue);
      expect(app.backend.playlistsCalls, 2);
    });

    test('a reload shows what changed in the backend', () async {
      final app = await _start();
      app.container.listen(playlistsProvider, (_, _) {});
      await app.loaded();
      app.backend.playlists = [
        samplePlaylist(title: 'One'),
        samplePlaylist(id: 'p2', title: 'Two'),
      ];

      await app.container.read(playlistsProvider.notifier).reload();

      expect(app.playlists.value?.map((p) => p.title), ['One', 'Two']);
    });

    test(
      'a user who logs out while it works does not break anything',
      () async {
        final answer = Completer<void>();
        final backend = FakeAuthBackend()
          ..playlistsAnswer = (options) async {
            await answer.future;
            return jsonAnswer('[]', 200);
          };
        final app = await _start(backend: backend);
        app.container.listen(playlistsProvider, (_, _) {});
        final reloading = app.container
            .read(playlistsProvider.notifier)
            .reload();

        await app.container.read(authControllerProvider.notifier).signOut();
        await pumpEventQueue();
        answer.complete();
        await reloading;
        await pumpEventQueue();

        // The test fails by itself if an error came out of nowhere.
        expect(app.playlists.isLoading, isFalse);
      },
    );
  });

  group('created (a playlist was just made)', () {
    Playlist made(String id, String title) =>
        Playlist.fromAnswer(samplePlaylist(id: id, title: title, tracks: []))!;

    test('the new playlist goes first, and nothing is asked again', () async {
      final app = await _start();
      app.container.listen(playlistsProvider, (_, _) {});
      await app.loaded();

      await app.container
          .read(playlistsProvider.notifier)
          .created(made('new', 'Brand new'));

      expect(app.playlists.value?.map((p) => p.title), [
        'Brand new',
        'Late Night Coding Radio',
      ]);
      expect(app.backend.playlistsCalls, 1);
    });

    test('the same playlist twice is only once', () async {
      final app = await _start();
      app.container.listen(playlistsProvider, (_, _) {});
      await app.loaded();
      final notifier = app.container.read(playlistsProvider.notifier);

      await notifier.created(made('new', 'Brand new'));
      await notifier.created(made('new', 'Brand new, again'));

      expect(app.playlists.value?.map((p) => p.title), [
        'Brand new, again',
        'Late Night Coding Radio',
      ]);
    });

    test(
      'when the list is not there (a problem), the list is loaded again',
      () async {
        var serverIsBack = false;
        final backend = FakeAuthBackend()
          ..playlistsAnswer = (options) async {
            if (!serverIsBack) return _serverIsOff(options);
            return jsonAnswer(
              jsonEncode([samplePlaylist(id: 'new', title: 'Brand new')]),
              200,
            );
          };
        final app = await _start(backend: backend);
        app.container.listen(playlistsProvider, (_, _) {});
        await app.loaded();
        expect(app.playlists.hasError, isTrue);

        serverIsBack = true;
        await app.container
            .read(playlistsProvider.notifier)
            .created(made('new', 'Brand new'));

        expect(app.playlists.value?.single.title, 'Brand new');
        expect(app.backend.playlistsCalls, 2);
      },
    );
  });

  group('changed (a song was added or removed in the editor)', () {
    Playlist seedWith(int songs) {
      final seed = Playlist.fromAnswer(samplePlaylist())!;
      return seed.withTracks(seed.tracks.take(songs).toList(), count: songs);
    }

    test(
      'the playlist is replaced in the same place, nothing is asked',
      () async {
        final backend = FakeAuthBackend()
          ..playlists = [
            samplePlaylist(id: 'a', title: 'First'),
            samplePlaylist(id: 'b', title: 'Second'),
            samplePlaylist(id: 'c', title: 'Third'),
          ];
        final app = await _start(backend: backend);
        app.container.listen(playlistsProvider, (_, _) {});
        await app.loaded();
        final second = app.playlists.value![1];

        app.container
            .read(playlistsProvider.notifier)
            .changed(second.withTracks(const [], count: 0));

        expect(app.playlists.value?.map((p) => p.id), ['a', 'b', 'c']);
        expect(app.playlists.value?[1].tracksCount, 0);
        expect(app.playlists.value?[0].tracksCount, 3);
        expect(app.playlists.value?[2].tracksCount, 3);
        expect(app.backend.playlistsCalls, 1);
      },
    );

    test('a playlist that is not in the list is left out', () async {
      final app = await _start();
      app.container.listen(playlistsProvider, (_, _) {});
      await app.loaded();

      app.container
          .read(playlistsProvider.notifier)
          .changed(
            Playlist.fromAnswer(samplePlaylist(id: 'other', title: 'Other'))!,
          );

      expect(app.playlists.value?.map((p) => p.id), [
        'bc1cc07a-3f31-418b-8019-ea0094138a6c',
      ]);
    });

    test('a list that is not there is left alone', () async {
      final backend = FakeAuthBackend()..playlistsAnswer = _serverIsOff;
      final app = await _start(backend: backend);
      app.container.listen(playlistsProvider, (_, _) {});
      await app.loaded();

      app.container.read(playlistsProvider.notifier).changed(seedWith(1));

      expect(app.playlists.hasError, isTrue);
    });
  });

  group('a reload that is late', () {
    test('an answer that comes after another user logged in is not put in '
        'the data of that user', () async {
      final late = Completer<void>();
      var calls = 0;
      final backend = FakeAuthBackend()
        ..playlistsAnswer = (options) async {
          calls++;
          if (calls == 2) {
            await late.future;
            return jsonAnswer(
              jsonEncode([samplePlaylist(title: 'Late, of the first user')]),
              200,
            );
          }
          return jsonAnswer(
            jsonEncode([samplePlaylist(title: 'Call number $calls')]),
            200,
          );
        };
      final app = await _start(backend: backend);
      app.container.listen(playlistsProvider, (_, _) {});
      await app.loaded();
      expect(app.playlists.value?.single.title, 'Call number 1');

      // The first user taps Try again; the answer is slow.
      final reloading = app.container.read(playlistsProvider.notifier).reload();
      await pumpEventQueue();
      await app.container.read(authControllerProvider.notifier).signOut();
      await pumpEventQueue();
      app.backend
        ..validAccess = 'access-9'
        ..validRefresh = 'refresh-9';
      await app.container
          .read(authControllerProvider.notifier)
          .signIn(
            const AuthSession(
              accessToken: 'access-9',
              refreshToken: 'refresh-9',
            ),
          );
      await pumpEventQueue();
      await app.loaded();
      // (The sign out loaded once with no login, so the new user is call number 4.)
      final second = app.playlists.value?.single.title;
      expect(second, startsWith('Call number'));

      late.complete();
      await reloading;
      await pumpEventQueue();

      expect(app.playlists.value?.single.title, second);
      expect(app.playlists.value?.single.title, isNot(contains('Late')));
    });
  });

  group('a new login', () {
    const bob = AuthSession(accessToken: 'access-9', refreshToken: 'refresh-9');

    test('a log out and a log in as another user load the playlists again (the '
        'private playlists of the first user are never shown to the second '
        'one)', () async {
      final app = await _start();
      app.container.listen(playlistsProvider, (_, _) {}); // keep it alive
      await app.loaded();
      expect(app.playlists.value?.single.title, 'Late Night Coding Radio');

      await app.container.read(authControllerProvider.notifier).signOut();
      await pumpEventQueue();
      app.backend
        ..playlists = [samplePlaylist(id: 'b1', title: 'Playlist of Bob')]
        ..validAccess = 'access-9'
        ..validRefresh = 'refresh-9';
      await app.container.read(authControllerProvider.notifier).signIn(bob);
      await pumpEventQueue();
      await app.loaded();

      expect(app.playlists.value?.single.title, 'Playlist of Bob');
      expect(app.backend.log, contains('GET playlists/ Bearer access-9'));
    });

    test('an answer that comes late for the first user is not put in the data '
        'of the second one', () async {
      final first = Completer<void>();
      var calls = 0;
      final backend = FakeAuthBackend()
        ..playlistsAnswer = (options) async {
          calls++;
          if (calls == 1) {
            await first.future;
            return jsonAnswer(
              jsonEncode([samplePlaylist(title: 'Of the first user')]),
              200,
            );
          }
          return jsonAnswer(
            jsonEncode([samplePlaylist(title: 'Of the second user')]),
            200,
          );
        };
      final app = await _start(backend: backend);
      app.container.listen(playlistsProvider, (_, _) {});
      // The first user is still waiting when the second one logs in.
      await app.container.read(authControllerProvider.notifier).signOut();
      await pumpEventQueue();
      await app.container.read(authControllerProvider.notifier).signIn(bob);
      await pumpEventQueue();
      await app.loaded();
      first.complete();
      await pumpEventQueue();

      expect(app.playlists.value?.single.title, 'Of the second user');
    });
  });
}
