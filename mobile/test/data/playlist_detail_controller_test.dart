import 'dart:async';
import 'dart:convert';

import 'package:app/core/api/api_client.dart';
import 'package:app/core/api/api_exception.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:app/data/auth_controller.dart';
import 'package:app/data/auth_session.dart';
import 'package:app/data/playlist.dart';
import 'package:app/data/playlist_detail_controller.dart';
import 'package:app/data/playlists_controller.dart';
import 'package:app/data/track.dart';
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

Future<_App> _start({FakeAuthBackend? backend, DateTime? now}) async {
  final fake = backend ?? FakeAuthBackend();
  final container = ProviderContainer(
    overrides: [
      if (now != null) clockProvider.overrideWithValue(() => now),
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

  group('addTrack and removeTrack', () {
    const lucky = Track(
      id: '3135556',
      title: 'Get Lucky',
      artist: 'Daft Punk',
      durationSec: 369,
    );
    const firstRow = '44367cf3-231f-426b-b85d-ef740149aec4';

    Future<_App> loadedApp({FakeAuthBackend? backend}) async {
      final app = await _start(backend: backend);
      app.container.listen(playlistDetailProvider(_seed), (_, _) {});
      await app.loaded();
      return app;
    }

    PlaylistDetailController notifierOf(_App app) =>
        app.container.read(playlistDetailProvider(_seed).notifier);

    test(
      'a song that is added goes at the end, and the count goes up',
      () async {
        final app = await loadedApp();

        await notifierOf(app).addTrack(lucky);

        final playlist = app.detail().value!.playlist;
        expect(playlist.tracks.map((t) => t.title), [
          'Resonance',
          'Midnight City',
          'Strobe',
          'Get Lucky',
        ]);
        expect(playlist.tracksCount, 4);
        expect(playlist.tracks.last.position, 4000.0);
        expect(app.backend.addedPlaylistTracks.single['track_id'], '3135556');
        // The members are not touched, and nothing is loaded again.
        expect(app.detail().value?.members, hasLength(2));
        expect(app.backend.playlistDetailCalls, 1);
      },
    );

    test('a problem of the backend is thrown and nothing changes', () async {
      final backend = FakeAuthBackend()..addPlaylistTrackAnswer = _serverIsOff;
      final app = await loadedApp(backend: backend);

      await expectLater(
        notifierOf(app).addTrack(lucky),
        throwsA(isA<ApiException>()),
      );

      expect(app.detail().value?.playlist.tracks, hasLength(3));
      expect(app.detail().value?.playlist.tracksCount, 3);
    });

    test('a song that is removed goes, and the count goes down', () async {
      final app = await loadedApp();

      await notifierOf(app).removeTrack(firstRow);

      final playlist = app.detail().value!.playlist;
      expect(playlist.tracks.map((t) => t.title), ['Midnight City', 'Strobe']);
      expect(playlist.tracksCount, 2);
      expect(app.backend.removedPlaylistTracks, [firstRow]);
    });

    test(
      'a song that somebody removed first (404) is gone: no problem',
      () async {
        final app = await loadedApp();
        // The backend lost the row; the page still shows it.
        app.backend.playlists = [
          samplePlaylist(
            tracks: [
              for (final row in samplePlaylist()['tracks'] as List)
                if ((row as Map)['id'] != firstRow) row as Map<String, Object?>,
            ],
          ),
        ];

        await notifierOf(app).removeTrack(firstRow);

        expect(app.detail().value?.playlist.tracks, hasLength(2));
        expect(app.detail().value?.playlist.tracksCount, 2);
      },
    );

    test('any other problem is thrown and the song stays', () async {
      final backend = FakeAuthBackend()
        ..removePlaylistTrackAnswer = _serverIsOff;
      final app = await loadedApp(backend: backend);

      await expectLater(
        notifierOf(app).removeTrack(firstRow),
        throwsA(isA<ApiException>()),
      );

      expect(app.detail().value?.playlist.tracks, hasLength(3));
      expect(app.detail().value?.playlist.tracksCount, 3);
    });

    test('a 403 is thrown with the sentence of the backend', () async {
      final backend = FakeAuthBackend()
        ..playlists = [samplePlaylist(requiresLicense: true, myRole: 'VIEWER')];
      final app = await loadedApp(backend: backend);

      await expectLater(
        notifierOf(app).removeTrack(firstRow),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            contains('editor permissions'),
          ),
        ),
      );

      expect(app.detail().value?.playlist.tracks, hasLength(3));
    });

    test(
      'a removal of a row that the page does not have changes nothing',
      () async {
        final app = await loadedApp();
        final before = app.detail().value;

        await notifierOf(app).removeTrack('not-a-row');

        expect(app.detail().value?.playlist.tracks, hasLength(3));
        expect(app.detail().value?.playlist.tracksCount, 3);
        expect(identical(app.detail().value, before), isTrue);
      },
    );

    test(
      'the Library gets the new songs, in place, when it is loaded',
      () async {
        final app = await loadedApp();
        app.container.listen(playlistsProvider, (_, _) {});
        await app.container.read(playlistsProvider.future);

        await notifierOf(app).addTrack(lucky);

        final library = app.container.read(playlistsProvider).value!;
        expect(library.single.tracks, hasLength(4));
        expect(library.single.tracksCount, 4);
        expect(app.backend.playlistsCalls, 1);

        await notifierOf(app).removeTrack(firstRow);

        expect(
          app.container.read(playlistsProvider).value!.single.tracksCount,
          3,
        );
      },
    );

    test('the Library is not loaded just for this', () async {
      final app = await loadedApp();

      await notifierOf(app).addTrack(lucky);
      await pumpEventQueue();

      expect(app.backend.playlistsCalls, 0);
    });

    test(
      'an answer that comes after a reload is not put in the new data',
      () async {
        final answer = Completer<void>();
        final backend = FakeAuthBackend()
          ..addPlaylistTrackAnswer = (options) async {
            await answer.future;
            return jsonAnswer(
              jsonEncode(samplePlaylistTrack(id: 'late-row', title: 'Late')),
              201,
            );
          };
        final app = await loadedApp(backend: backend);
        final adding = notifierOf(app).addTrack(lucky);

        await notifierOf(app).reload();
        answer.complete();
        await adding;

        expect(
          app.detail().value?.playlist.tracks.map((t) => t.id),
          isNot(contains('late-row')),
        );
        expect(app.detail().value?.playlist.tracksCount, 3);
      },
    );

    test('a row that a reload brought already is not added twice', () async {
      final answer = Completer<void>();
      final backend = FakeAuthBackend()
        ..addPlaylistTrackAnswer = (options) async {
          await answer.future;
          return jsonAnswer(
            jsonEncode(samplePlaylistTrack(id: firstRow, title: 'Resonance')),
            201,
          );
        };
      final app = await loadedApp(backend: backend);

      final adding = notifierOf(app).addTrack(lucky);
      answer.complete();
      await adding;

      expect(app.detail().value?.playlist.tracks, hasLength(3));
      expect(app.detail().value?.playlist.tracksCount, 3);
    });

    test(
      'a page that is closed while the backend answers does not break',
      () async {
        final answer = Completer<void>();
        final backend = FakeAuthBackend()
          ..addPlaylistTrackAnswer = (options) async {
            await answer.future;
            return jsonAnswer(jsonEncode(samplePlaylistTrack(id: 'x')), 201);
          };
        final app = await _start(backend: backend);
        final subscription = app.container.listen(
          playlistDetailProvider(_seed),
          (_, _) {},
        );
        await app.loaded();
        final adding = notifierOf(app).addTrack(lucky);

        subscription.close();
        await pumpEventQueue();
        answer.complete();
        await adding;
        await pumpEventQueue();

        // The test fails by itself if an error came out of nowhere.
        expect(app.backend.addedPlaylistTracks, hasLength(1));
      },
    );
  });

  group('move (the handle of a row)', () {
    const rowA = '44367cf3-231f-426b-b85d-ef740149aec4';
    const rowB = '31d85db2-0639-4edc-863b-329f623c1a43';
    const rowC = '3eddcd93-8c37-495a-8bce-9064163d27d6';

    Future<_App> loadedApp() async {
      final app = await _start();
      app.container.listen(playlistDetailProvider(_seed), (_, _) {});
      await app.loaded();
      return app;
    }

    PlaylistDetailController notifierOf(_App app) =>
        app.container.read(playlistDetailProvider(_seed).notifier);

    List<String> ids(_App app) =>
        app.detail().value!.playlist.tracks.map((t) => t.id).toList();

    test(
      'the list shows the new order at once, and nothing is asked',
      () async {
        final app = await loadedApp();

        notifierOf(app).move(0, 2);

        expect(ids(app), [rowB, rowC, rowA]);
        expect(app.backend.playlistDetailCalls, 1);
        expect(
          app.backend.log.where((line) => line.startsWith('PUT')),
          isEmpty,
        );
      },
    );

    test('the moved song has the number the backend will give it', () async {
      final app = await loadedApp();

      notifierOf(app).move(0, 2);

      final tracks = app.detail().value!.playlist.tracks;
      expect(tracks.map((t) => t.position), [2000.0, 3000.0, 4000.0]);
    });

    test('the count, the title and the people do not change', () async {
      final app = await loadedApp();

      notifierOf(app).move(2, 0);

      final detail = app.detail().value!;
      expect(detail.playlist.tracksCount, 3);
      expect(detail.playlist.title, 'Late Night Coding Radio');
      expect(detail.playlist.version, 1);
      expect(detail.members, hasLength(2));
    });

    test('to the top and back down', () async {
      final app = await loadedApp();

      notifierOf(app).move(2, 0);
      expect(ids(app), [rowC, rowA, rowB]);

      notifierOf(app).move(0, 2);
      expect(ids(app), [rowA, rowB, rowC]);
    });

    test(
      'the same place, or a place that is not there, changes nothing',
      () async {
        final app = await loadedApp();
        final before = app.detail().value;

        notifierOf(app).move(1, 1);
        notifierOf(app).move(-1, 0);
        notifierOf(app).move(0, 3);
        notifierOf(app).move(5, 1);

        expect(identical(app.detail().value, before), isTrue);
      },
    );

    test('nothing happens while the playlist is not loaded', () async {
      final backend = FakeAuthBackend()..playlistDetailAnswer = _serverIsOff;
      final app = await _start(backend: backend);
      app.container.listen(playlistDetailProvider(_seed), (_, _) {});
      await app.loaded();

      notifierOf(app).move(0, 1);

      expect(app.detail().hasError, isTrue);
    });

    test('the Library gets the new order when it is loaded', () async {
      final app = await loadedApp();
      app.container.listen(playlistsProvider, (_, _) {});
      await app.container.read(playlistsProvider.future);

      notifierOf(app).move(0, 2);

      final library = app.container.read(playlistsProvider).value!;
      expect(library.single.tracks.map((t) => t.id), [rowB, rowC, rowA]);
      expect(app.backend.playlistsCalls, 1);
    });

    test('the page may be closed: a move after that does not break', () async {
      final app = await _start();
      final subscription = app.container.listen(
        playlistDetailProvider(_seed),
        (_, _) {},
      );
      await app.loaded();
      final notifier = notifierOf(app);

      subscription.close();
      await pumpEventQueue();
      notifier.move(0, 1);
      await pumpEventQueue();
    });
  });

  group('saving a move', () {
    const rowA = '44367cf3-231f-426b-b85d-ef740149aec4';
    const rowB = '31d85db2-0639-4edc-863b-329f623c1a43';
    const rowC = '3eddcd93-8c37-495a-8bce-9064163d27d6';
    final noon = DateTime.utc(2026, 10, 27, 12);

    Future<_App> loadedApp({FakeAuthBackend? backend}) async {
      final app = await _start(backend: backend, now: noon);
      app.container.listen(playlistDetailProvider(_seed), (_, _) {});
      await app.loaded();
      return app;
    }

    PlaylistDetailController notifierOf(_App app) =>
        app.container.read(playlistDetailProvider(_seed).notifier);

    List<String> ids(_App app) =>
        app.detail().value!.playlist.tracks.map((t) => t.id).toList();

    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await pumpEventQueue();
      }
    }

    test(
      'the move is sent with the song, its neighbours and the version',
      () async {
        final app = await loadedApp();

        notifierOf(app).move(0, 2);
        await settle();

        expect(app.backend.reorders, [
          {
            'track_id': rowA,
            'prev_position': 3000.0,
            'next_position': null,
            'expected_version': 1,
          },
        ]);
      },
    );

    test('a move to the top has no song above', () async {
      final app = await loadedApp();

      notifierOf(app).move(2, 0);
      await settle();

      expect(app.backend.reorders.single, containsPair('prev_position', null));
      expect(
        app.backend.reorders.single,
        containsPair('next_position', 1000.0),
      );
    });

    test(
      'a good answer gives the new version and the number of the backend',
      () async {
        final app = await loadedApp();

        notifierOf(app).move(0, 2);
        await settle();

        final playlist = app.detail().value!.playlist;
        expect(playlist.version, 2);
        expect(ids(app), [rowB, rowC, rowA]);
        expect(playlist.tracks.map((t) => t.position), [
          2000.0,
          3000.0,
          4000.0,
        ]);
        expect(app.detail().value!.conflictAt, isNull);
        expect(app.detail().value!.problem, isNull);
      },
    );

    test(
      'the number that the backend gives is the one that the list keeps',
      () async {
        final backend = FakeAuthBackend()
          ..reorderAnswer = (options) async => jsonAnswer(
            jsonEncode({
              'message': 'ok',
              'new_version': 5,
              'new_position': 4321.5,
            }),
            200,
          );
        final app = await loadedApp(backend: backend);

        notifierOf(app).move(0, 2);
        await settle();

        final playlist = app.detail().value!.playlist;
        expect(playlist.version, 5);
        expect(playlist.tracks.last.id, rowA);
        expect(playlist.tracks.last.position, 4321.5);
      },
    );

    test('the Library gets the saved order and version', () async {
      final app = await loadedApp();
      app.container.listen(playlistsProvider, (_, _) {});
      await app.container.read(playlistsProvider.future);

      notifierOf(app).move(0, 2);
      await settle();

      final library = app.container.read(playlistsProvider).value!.single;
      expect(library.version, 2);
      expect(library.tracks.map((t) => t.id), [rowB, rowC, rowA]);
      expect(app.backend.playlistsCalls, 1);
    });

    test(
      'a second move waits for the first and carries the new version',
      () async {
        final gate = Completer<void>();
        final backend = FakeAuthBackend()..holdReorders = gate.future;
        final app = await loadedApp(backend: backend);

        notifierOf(app).move(0, 2);
        notifierOf(app).move(2, 0);
        await settle();

        expect(app.backend.reorders, hasLength(1));
        expect(ids(app), [rowA, rowB, rowC]);

        gate.complete();
        await settle();

        expect(app.backend.reorders.map((b) => b['expected_version']), [1, 2]);
        expect(app.detail().value!.playlist.version, 3);
        expect(ids(app), [rowA, rowB, rowC]);
      },
    );

    test('the second move uses the number that the first one got', () async {
      final app = await loadedApp();

      notifierOf(app).move(0, 2);
      notifierOf(app).move(1, 0);
      await settle();

      // A is at the end (4000); C moves to the top, in front of B (2000): half of 2000.
      expect(app.backend.reorders[1]['next_position'], 2000.0);
      expect(ids(app), [rowC, rowB, rowA]);
    });

    test('a drop that changes nothing sends nothing', () async {
      final app = await loadedApp();

      notifierOf(app).move(1, 1);
      notifierOf(app).move(0, 9);
      await settle();

      expect(app.backend.reorders, isEmpty);
    });

    group('a conflict (409)', () {
      test(
        'the list is loaded again, the other order wins, the card is told',
        () async {
          final app = await loadedApp();
          // Somebody puts C first and the version goes to 2; this phone does not know yet.
          app.backend.anotherUserMoves(_seed, rowC, 500.0);

          notifierOf(app).move(0, 1);
          await settle();

          final detail = app.detail().value!;
          expect(ids(app), [rowC, rowA, rowB]);
          expect(detail.playlist.version, 2);
          expect(detail.conflictAt, noon);
          expect(detail.problem, isNull);
          expect(app.backend.playlistDetailCalls, 2);
          expect(app.backend.playlistMembersCalls, 2);
        },
      );

      test(
        'there is no spinner: the list stays while it is loaded again',
        () async {
          final app = await loadedApp();
          app.backend.anotherUserMoves(_seed, rowC, 500.0);
          final states = <bool>[];
          app.container.listen(playlistDetailProvider(_seed), (_, next) {
            states.add(next.isLoading);
          });

          notifierOf(app).move(0, 1);
          await settle();

          expect(states, isNot(contains(true)));
        },
      );

      test('the moves that wait behind it are not sent', () async {
        final gate = Completer<void>();
        final backend = FakeAuthBackend()..holdReorders = gate.future;
        final app = await loadedApp(backend: backend);
        app.backend.anotherUserMoves(_seed, rowC, 500.0);

        notifierOf(app).move(0, 1);
        notifierOf(app).move(1, 0);
        notifierOf(app).move(2, 0);
        gate.complete();
        await settle();

        expect(app.backend.reorders, hasLength(1));
        expect(ids(app), [rowC, rowA, rowB]);
      });

      test(
        'the next move is saved with the new version, and the card stays',
        () async {
          final app = await loadedApp();
          app.backend.anotherUserMoves(_seed, rowC, 500.0);
          notifierOf(app).move(0, 1);
          await settle();

          notifierOf(app).move(2, 0);
          await settle();

          expect(app.backend.reorders.last['expected_version'], 2);
          expect(app.detail().value!.playlist.version, 3);
          expect(app.detail().value!.conflictAt, noon);
        },
      );

      test('a drop while the list is loaded again is ignored', () async {
        final app = await loadedApp();
        app.backend.anotherUserMoves(_seed, rowC, 500.0);
        final gate = Completer<void>();
        app.backend.playlistDetailAnswer = (options) async {
          await gate.future;
          return jsonAnswer(jsonEncode(app.backend.playlists.single), 200);
        };

        notifierOf(app).move(0, 1);
        await pumpEventQueue();
        notifierOf(app).move(0, 2);
        gate.complete();
        await settle();

        expect(app.backend.reorders, hasLength(1));
        expect(ids(app), [rowC, rowA, rowB]);
      });

      test(
        'when the list cannot be loaded again the state is the problem',
        () async {
          final app = await loadedApp();
          app.backend.anotherUserMoves(_seed, rowC, 500.0);
          app.backend.playlistDetailAnswer = _serverIsOff;

          notifierOf(app).move(0, 1);
          await settle();

          expect(app.detail().hasError, isTrue);
        },
      );

      test('a second conflict gives a new time', () async {
        final app = await loadedApp();
        app.backend.anotherUserMoves(_seed, rowC, 500.0);
        notifierOf(app).move(0, 1);
        await settle();
        app.backend.anotherUserMoves(_seed, rowB, 100.0);

        notifierOf(app).move(0, 1);
        await settle();

        expect(ids(app), [rowB, rowC, rowA]);
        expect(app.detail().value!.playlist.version, 3);
        expect(app.detail().value!.conflictAt, noon);
      });
    });

    group('a problem that is not a conflict', () {
      test('the songs go back to the order of the backend, and the problem is told', () async {
        final backend = FakeAuthBackend()..reorderAnswer = _serverIsOff;
        final app = await loadedApp(backend: backend);

        notifierOf(app).move(0, 2);
        expect(ids(app), [rowB, rowC, rowA]);
        await settle();

        final detail = app.detail().value!;
        expect(ids(app), [rowA, rowB, rowC]);
        expect(detail.playlist.tracks.map((t) => t.position), [
          1000.0,
          2000.0,
          3000.0,
        ]);
        expect(detail.playlist.version, 1);
        expect(detail.problem, isNotNull);
        expect(detail.problem, contains('server'));
        expect(detail.conflictAt, isNull);
        expect(app.backend.playlistDetailCalls, 1);
      });

      test(
        'a 403 puts the songs back with the sentence of the backend',
        () async {
          final backend = FakeAuthBackend()
            ..playlists = [
              samplePlaylist(requiresLicense: true, myRole: 'VIEWER'),
            ];
          final app = await loadedApp(backend: backend);

          notifierOf(app).move(0, 2);
          await settle();

          expect(ids(app), [rowA, rowB, rowC]);
          expect(
            app.detail().value!.problem,
            'You do not have editor permissions for this licensed playlist.',
          );
        },
      );

      test('the moves that wait behind it are not sent', () async {
        final gate = Completer<void>();
        final backend = FakeAuthBackend()
          ..holdReorders = gate.future
          ..reorderAnswer = _serverIsOff;
        final app = await loadedApp(backend: backend);

        notifierOf(app).move(0, 2);
        notifierOf(app).move(1, 0);
        gate.complete();
        await settle();

        expect(app.backend.reorders, hasLength(1));
        expect(ids(app), [rowA, rowB, rowC]);
      });

      test('a song that was added in the meantime stays', () async {
        final gate = Completer<void>();
        final backend = FakeAuthBackend()
          ..holdReorders = gate.future
          ..reorderAnswer = _serverIsOff;
        final app = await loadedApp(backend: backend);

        notifierOf(app).move(0, 2);
        await notifierOf(
          app,
        ).addTrack(const Track(id: '777', title: 'Added', artist: 'Someone'));
        gate.complete();
        await settle();

        expect(app.detail().value!.playlist.tracks.map((t) => t.title), [
          'Resonance',
          'Midnight City',
          'Strobe',
          'Added',
        ]);
        expect(app.detail().value!.playlist.tracksCount, 4);
      });

      test('a song that was removed in the meantime stays removed', () async {
        final gate = Completer<void>();
        final backend = FakeAuthBackend()
          ..holdReorders = gate.future
          ..reorderAnswer = _serverIsOff;
        final app = await loadedApp(backend: backend);

        notifierOf(app).move(0, 2);
        await notifierOf(app).removeTrack(rowB);
        gate.complete();
        await settle();

        expect(ids(app), [rowA, rowC]);
      });

      test('a new move takes the problem away at once', () async {
        final backend = FakeAuthBackend()..reorderAnswer = _serverIsOff;
        final app = await loadedApp(backend: backend);
        notifierOf(app).move(0, 2);
        await settle();
        expect(app.detail().value!.problem, isNotNull);
        final gate = Completer<void>();
        backend.holdReorders = gate.future;

        notifierOf(app).move(0, 1);

        expect(app.detail().value!.problem, isNull);
        gate.complete();
        await settle();
      });

      test('adding a song takes the problem away', () async {
        final backend = FakeAuthBackend()..reorderAnswer = _serverIsOff;
        final app = await loadedApp(backend: backend);
        notifierOf(app).move(0, 2);
        await settle();
        expect(app.detail().value!.problem, isNotNull);

        await notifierOf(
          app,
        ).addTrack(const Track(id: '777', title: 'Added', artist: 'Someone'));

        expect(app.detail().value!.problem, isNull);
        expect(app.detail().value!.playlist.tracks.last.title, 'Added');
      });

      test(
        'a page that is closed while a song is added or removed does not break',
        () async {
          final gate = Completer<void>();
          final backend = FakeAuthBackend()
            ..addPlaylistTrackAnswer = (options) async {
              await gate.future;
              return jsonAnswer(jsonEncode(samplePlaylistTrack(id: 'x')), 201);
            }
            ..removePlaylistTrackAnswer = (options) async {
              await gate.future;
              return jsonAnswer('{"message": "ok"}', 200);
            };
          final app = await _start(backend: backend, now: noon);
          final subscription = app.container.listen(
            playlistDetailProvider(_seed),
            (_, _) {},
          );
          await app.loaded();
          final notifier = notifierOf(app);
          final adding = notifier.addTrack(
            const Track(id: '777', title: 'Added', artist: 'Someone'),
          );
          final removing = notifier.removeTrack(rowA);

          subscription.close();
          await pumpEventQueue();
          gate.complete();
          await adding;
          await removing;
          await pumpEventQueue();

          // The test fails by itself if an error came out of nowhere.
          expect(app.backend.addedPlaylistTracks, hasLength(1));
        },
      );

      test('removing a song takes the problem away', () async {
        final backend = FakeAuthBackend()..reorderAnswer = _serverIsOff;
        final app = await loadedApp(backend: backend);
        notifierOf(app).move(0, 2);
        await settle();
        expect(app.detail().value!.problem, isNotNull);

        await notifierOf(app).removeTrack(rowB);

        expect(app.detail().value!.problem, isNull);
      });
    });

    group('the notices', () {
      test(
        'acknowledgeConflict takes the card away and keeps the rest',
        () async {
          final app = await loadedApp();
          app.backend.anotherUserMoves(_seed, rowC, 500.0);
          notifierOf(app).move(0, 1);
          await settle();
          final before = app.detail().value!;

          notifierOf(app).acknowledgeConflict();

          final after = app.detail().value!;
          expect(after.conflictAt, isNull);
          expect(after.playlist, same(before.playlist));
          expect(after.members, same(before.members));
        },
      );

      test(
        'dismissProblem takes the banner away and keeps the conflict',
        () async {
          final app = await loadedApp();
          app.backend.anotherUserMoves(_seed, rowC, 500.0);
          notifierOf(app).move(0, 1);
          await settle();
          app.backend.reorderAnswer = _serverIsOff;
          notifierOf(app).move(0, 1);
          await settle();
          expect(app.detail().value!.problem, isNotNull);
          expect(app.detail().value!.conflictAt, noon);

          notifierOf(app).dismissProblem();

          expect(app.detail().value!.problem, isNull);
          expect(app.detail().value!.conflictAt, noon);
        },
      );

      test('with nothing to take away the state does not change', () async {
        final app = await loadedApp();
        final before = app.detail().value;

        notifierOf(app).acknowledgeConflict();
        notifierOf(app).dismissProblem();

        expect(identical(app.detail().value, before), isTrue);
      });

      test(
        'a page that is closed: the two callbacks do nothing and do not break',
        () async {
          final app = await _start(now: noon);
          final subscription = app.container.listen(
            playlistDetailProvider(_seed),
            (_, _) {},
          );
          await app.loaded();
          final notifier = notifierOf(app);

          subscription.close();
          await pumpEventQueue();
          notifier.acknowledgeConflict();
          notifier.dismissProblem();
          await pumpEventQueue();
        },
      );

      test('a reload takes both away', () async {
        final app = await loadedApp();
        app.backend.anotherUserMoves(_seed, rowC, 500.0);
        notifierOf(app).move(0, 1);
        await settle();
        expect(app.detail().value!.conflictAt, isNotNull);

        await notifierOf(app).reload();

        expect(app.detail().value!.conflictAt, isNull);
        expect(app.detail().value!.problem, isNull);
      });

      test('add and remove keep the card', () async {
        final app = await loadedApp();
        app.backend.anotherUserMoves(_seed, rowC, 500.0);
        notifierOf(app).move(0, 1);
        await settle();

        await notifierOf(app).removeTrack(rowB);

        expect(app.detail().value!.conflictAt, noon);
      });
    });

    group('late answers', () {
      test(
        'an answer that comes after a reload is not put in the new data',
        () async {
          final gate = Completer<void>();
          final backend = FakeAuthBackend()..holdReorders = gate.future;
          final app = await loadedApp(backend: backend);
          notifierOf(app).move(0, 2);
          await pumpEventQueue();
          backend.holdReorders = null;

          await notifierOf(app).reload();
          gate.complete();
          await settle();

          // The reload brought what the backend had (the move was not saved when it looked).
          final playlist = app.detail().value!.playlist;
          expect(playlist.version, 1);
          expect(playlist.tracks.map((t) => t.id), [rowA, rowB, rowC]);
        },
      );

      test(
        'a page that is closed while the backend answers does not break',
        () async {
          final gate = Completer<void>();
          final backend = FakeAuthBackend()
            ..holdReorders = gate.future
            ..reorderAnswer = _serverIsOff;
          final app = await _start(backend: backend, now: noon);
          final subscription = app.container.listen(
            playlistDetailProvider(_seed),
            (_, _) {},
          );
          await app.loaded();
          notifierOf(app).move(0, 2);

          subscription.close();
          await pumpEventQueue();
          gate.complete();
          await settle();

          // The test fails by itself if an error came out of nowhere.
          expect(app.backend.reorders, hasLength(1));
        },
      );

      test(
        'a page that is closed while the list is loaded again does not break',
        () async {
          final gate = Completer<void>();
          final app = await _start(now: noon);
          final subscription = app.container.listen(
            playlistDetailProvider(_seed),
            (_, _) {},
          );
          await app.loaded();
          app.backend.anotherUserMoves(_seed, rowC, 500.0);
          app.backend.playlistDetailAnswer = (options) async {
            await gate.future;
            return jsonAnswer(jsonEncode(app.backend.playlists.single), 200);
          };
          notifierOf(app).move(0, 1);
          await pumpEventQueue();

          subscription.close();
          await pumpEventQueue();
          gate.complete();
          await settle();
        },
      );
    });
  });

  group('PlaylistDetail', () {
    final playlist = Playlist.fromAnswer(samplePlaylist())!;
    final other = Playlist.fromAnswer(samplePlaylist(title: 'Other'))!;
    final at = DateTime.utc(2026, 10, 27, 12);

    test('has no conflict and no problem at first', () {
      final detail = PlaylistDetail(playlist: playlist, members: const []);

      expect(detail.conflictAt, isNull);
      expect(detail.problem, isNull);
    });

    test('each copy changes one thing and keeps the others', () {
      final detail = PlaylistDetail(
        playlist: playlist,
        members: const [],
        conflictAt: at,
        problem: 'Oops',
      );

      final newPlaylist = detail.withPlaylist(other);
      expect(newPlaylist.playlist, same(other));
      expect(newPlaylist.conflictAt, at);
      expect(newPlaylist.problem, 'Oops');
      expect(newPlaylist.members, same(detail.members));

      final noConflict = detail.withConflict(null);
      expect(noConflict.conflictAt, isNull);
      expect(noConflict.problem, 'Oops');
      expect(noConflict.playlist, same(playlist));

      final newConflict = detail.withConflict(at.add(const Duration(hours: 1)));
      expect(newConflict.conflictAt, at.add(const Duration(hours: 1)));
      expect(newConflict.problem, 'Oops');

      final noProblem = detail.withProblem(null);
      expect(noProblem.problem, isNull);
      expect(noProblem.conflictAt, at);
      expect(noProblem.playlist, same(playlist));

      final newProblem = detail.withProblem('Again');
      expect(newProblem.problem, 'Again');
      expect(newProblem.conflictAt, at);
    });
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
