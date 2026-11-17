import 'dart:async';
import 'dart:convert';

import 'package:app/core/api/api_client.dart';
import 'package:app/core/api/api_exception.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:app/data/auth_controller.dart';
import 'package:app/data/auth_session.dart';
import 'package:app/data/playlist.dart';
import 'package:app/data/playlist_changes.dart';
import 'package:app/data/playlist_member.dart';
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

Future<_App> _start({
  FakeAuthBackend? backend,
  DateTime? now,
  DateTime Function()? clock,
}) async {
  final fake = backend ?? FakeAuthBackend();
  final container = ProviderContainer(
    overrides: [
      if (now != null) clockProvider.overrideWithValue(() => now),
      if (clock != null) clockProvider.overrideWithValue(clock),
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

/// The backend breaks (a 500): a problem that is **not** the network. (`_serverIsOff` is now the
/// offline mode, which keeps the change on the phone: see `playlist_detail_offline_test.dart`.)
Future<ResponseBody> _serverFails(RequestOptions options) async =>
    jsonAnswer('{"detail":"The server broke."}', 500);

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
      final backend = FakeAuthBackend()..addPlaylistTrackAnswer = _serverFails;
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
        ..removePlaylistTrackAnswer = _serverFails;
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
          app.backend.playlistDetailAnswer = _serverFails;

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
        final backend = FakeAuthBackend()..reorderAnswer = _serverFails;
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
          ..reorderAnswer = _serverFails;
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
          ..reorderAnswer = _serverFails;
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
          ..reorderAnswer = _serverFails;
        final app = await loadedApp(backend: backend);

        notifierOf(app).move(0, 2);
        await notifierOf(app).removeTrack(rowB);
        gate.complete();
        await settle();

        expect(ids(app), [rowA, rowC]);
      });

      test('a new move takes the problem away at once', () async {
        final backend = FakeAuthBackend()..reorderAnswer = _serverFails;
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
        final backend = FakeAuthBackend()..reorderAnswer = _serverFails;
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
        final backend = FakeAuthBackend()..reorderAnswer = _serverFails;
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
          app.backend.reorderAnswer = _serverFails;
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
            ..reorderAnswer = _serverFails;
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

  group('the songs from the socket and the catch up (mini phase 5.13)', () {
    const rowA = '44367cf3-231f-426b-b85d-ef740149aec4';
    const rowB = '31d85db2-0639-4edc-863b-329f623c1a43';
    const rowC = '3eddcd93-8c37-495a-8bce-9064163d27d6';
    final noon = DateTime.utc(2026, 10, 27, 12);

    PlaylistTrack row(String id, String title, double position) =>
        PlaylistTrack(
          id: id,
          trackId: id,
          title: title,
          artist: 'Artist',
          position: position,
        );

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

    group('applySynced', () {
      test(
        'shows the songs, the version and the count of the message',
        () async {
          final app = await loadedApp();

          notifierOf(app).applySynced([
            row(rowC, 'Strobe', 500),
            row(rowA, 'Resonance', 1000),
            row('x', 'New', 2000),
            row(rowB, 'Midnight City', 3000),
          ], 3);

          final playlist = app.detail().value!.playlist;
          expect(playlist.tracks.map((t) => t.id), [rowC, rowA, 'x', rowB]);
          expect(playlist.tracksCount, 4);
          expect(playlist.version, 3);
          expect(playlist.title, 'Late Night Coding Radio');
          expect(app.detail().value!.members, hasLength(2));
          expect(app.backend.playlistDetailCalls, 1);
        },
      );

      test('the Library gets the songs too', () async {
        final app = await loadedApp();
        app.container.listen(playlistsProvider, (_, _) {});
        await app.container.read(playlistsProvider.future);

        notifierOf(app).applySynced([row('x', 'Only one', 1000)], 2);

        final library = app.container.read(playlistsProvider).value!.single;
        expect(library.tracks.map((t) => t.id), ['x']);
        expect(library.tracksCount, 1);
        expect(library.version, 2);
      });

      test('the notices stay', () async {
        final app = await loadedApp();
        app.backend.anotherUserMoves(_seed, rowC, 500.0);
        notifierOf(app).move(0, 1);
        await settle();
        expect(app.detail().value!.conflictAt, noon);

        notifierOf(app).applySynced([row('x', 'Only one', 1000)], 9);

        expect(app.detail().value!.conflictAt, noon);
      });

      test('an older version is ignored, the same version and a newer one are shown', () async {
        final backend = FakeAuthBackend()
          ..playlists = [samplePlaylist(version: 5)];
        final app = await loadedApp(backend: backend);

        notifierOf(app).applySynced([row('old', 'Old', 1000)], 4);
        expect(ids(app), [rowA, rowB, rowC]);

        notifierOf(app).applySynced([row('same', 'Same', 1000)], 5);
        expect(ids(app), ['same']);

        notifierOf(app).applySynced([row('new', 'New', 1000)], 6);
        expect(ids(app), ['new']);
        expect(app.detail().value!.playlist.version, 6);
      });

      test('nothing happens while the playlist is not loaded', () async {
        final backend = FakeAuthBackend()..playlistDetailAnswer = _serverIsOff;
        final app = await loadedApp(backend: backend);

        notifierOf(app).applySynced([row('x', 'X', 1000)], 2);

        expect(app.detail().hasError, isTrue);
      });

      test(
        'a page that is closed: it does nothing and does not break',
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
          notifier.applySynced([row('x', 'X', 1000)], 2);
          await pumpEventQueue();
        },
      );

      test(
        'a move that fails goes back to the order of the last message',
        () async {
          final backend = FakeAuthBackend()..reorderAnswer = _serverFails;
          final app = await loadedApp(backend: backend);
          notifierOf(app).applySynced([
            row(rowC, 'Strobe', 500),
            row(rowA, 'Resonance', 1000),
            row(rowB, 'Midnight City', 2000),
          ], 2);

          notifierOf(app).move(0, 2);
          await settle();

          expect(ids(app), [rowC, rowA, rowB]);
        },
      );
    });

    group('while a move is being saved', () {
      test('the list is not replaced; the message waits and is shown after the save', () async {
        final gate = Completer<void>();
        final backend = FakeAuthBackend()..holdReorders = gate.future;
        final app = await loadedApp(backend: backend);
        notifierOf(app).move(0, 2);
        expect(ids(app), [rowB, rowC, rowA]);

        notifierOf(app).applySynced([
          row(rowB, 'Midnight City', 2000),
          row(rowC, 'Strobe', 3000),
          row(rowA, 'Resonance', 4000),
          row('x', 'Added by somebody', 5000),
        ], 2);

        expect(ids(app), [rowB, rowC, rowA]);
        gate.complete();
        await settle();

        expect(ids(app), [rowB, rowC, rowA, 'x']);
        expect(app.detail().value!.playlist.version, 2);
      });

      test('only the newest message that waited is shown', () async {
        final gate = Completer<void>();
        final backend = FakeAuthBackend()..holdReorders = gate.future;
        final app = await loadedApp(backend: backend);
        notifierOf(app).move(0, 2);

        notifierOf(app).applySynced([row('first', 'First', 1000)], 2);
        notifierOf(app).applySynced([row('second', 'Second', 1000)], 2);
        gate.complete();
        await settle();

        expect(ids(app), ['second']);
      });

      test('after two moves it waits for both', () async {
        final gate = Completer<void>();
        final backend = FakeAuthBackend()..holdReorders = gate.future;
        final app = await loadedApp(backend: backend);
        notifierOf(app)
          ..move(0, 2)
          ..move(2, 0);

        notifierOf(app).applySynced([row('waits', 'Waits', 1000)], 3);
        expect(ids(app), [rowA, rowB, rowC]);
        gate.complete();
        await settle();

        expect(ids(app), ['waits']);
      });

      test('a message that is older than the saved version is ignored when the save is done', () async {
        final gate = Completer<void>();
        final backend = FakeAuthBackend()..holdReorders = gate.future;
        final app = await loadedApp(backend: backend);
        notifierOf(app).move(0, 2);

        // Made before the move (version 1): the move gives the version 2.
        notifierOf(app).applySynced([row('old', 'Old', 1000)], 1);
        gate.complete();
        await settle();

        expect(ids(app), [rowB, rowC, rowA]);
        expect(app.detail().value!.playlist.version, 2);
      });

      test(
        'a message that waits is dropped by a conflict: the load is newer',
        () async {
          final gate = Completer<void>();
          final backend = FakeAuthBackend()..holdReorders = gate.future;
          final app = await loadedApp(backend: backend);
          app.backend.anotherUserMoves(_seed, rowC, 500.0);
          notifierOf(app).move(0, 1);
          notifierOf(app).applySynced([row('stale', 'Stale', 1000)], 2);

          gate.complete();
          await settle();

          expect(ids(app), [rowC, rowA, rowB]);
        },
      );

      test('a message that waits is dropped by Try again', () async {
        final gate = Completer<void>();
        final backend = FakeAuthBackend()..holdReorders = gate.future;
        final app = await loadedApp(backend: backend);
        notifierOf(app).move(0, 2);
        notifierOf(app).applySynced([row('stale', 'Stale', 1000)], 2);
        backend.holdReorders = null;

        await notifierOf(app).reload();
        gate.complete();
        await settle();

        expect(ids(app), [rowA, rowB, rowC]);
      });

      test('a move that fails: the message that waited is shown', () async {
        final gate = Completer<void>();
        final backend = FakeAuthBackend()
          ..holdReorders = gate.future
          ..reorderAnswer = _serverFails;
        final app = await loadedApp(backend: backend);
        notifierOf(app).move(0, 2);
        notifierOf(app).applySynced([
          row(rowC, 'Strobe', 500),
          row(rowA, 'Resonance', 1000),
          row(rowB, 'Midnight City', 2000),
        ], 2);

        gate.complete();
        await settle();

        expect(ids(app), [rowC, rowA, rowB]);
        expect(app.detail().value!.problem, isNotNull);
      });
    });

    group('while the user holds a song', () {
      test('what the socket brings waits, and shows when the song is let go where it was', () async {
        final app = await loadedApp();
        final notifier = notifierOf(app);

        notifier.dragStarted(1);
        notifier.applySynced([row('x', 'New', 1000)], 2);
        expect(ids(app), [rowA, rowB, rowC]);

        notifier.dragEnded(1);

        expect(ids(app), ['x']);
      });

      test('going back down to the place it had (the number one higher) frees the list too', () async {
        final app = await loadedApp();
        final notifier = notifierOf(app);

        notifier.dragStarted(1);
        notifier.applySynced([row('x', 'New', 1000)], 2);
        notifier.dragEnded(2);

        expect(ids(app), ['x']);
      });

      test(
        'when the song goes somewhere else the list stays held until it lands',
        () async {
          final gate = Completer<void>();
          final backend = FakeAuthBackend()..holdReorders = gate.future;
          final app = await loadedApp(backend: backend);
          final notifier = notifierOf(app);

          notifier.dragStarted(0);
          notifier.applySynced([row('x', 'Waits', 1000)], 2);
          notifier.dragEnded(2);
          expect(ids(app), [rowA, rowB, rowC]);

          notifier.move(0, 1);
          expect(ids(app), [rowB, rowA, rowC]);
          gate.complete();
          await settle();

          expect(ids(app), ['x']);
        },
      );

      test('only the newest message that waited is shown', () async {
        final app = await loadedApp();
        final notifier = notifierOf(app);

        notifier.dragStarted(0);
        notifier.applySynced([row('first', 'First', 1000)], 2);
        notifier.applySynced([row('second', 'Second', 1000)], 3);
        notifier.dragEnded(0);

        expect(ids(app), ['second']);
      });

      test('a catch up waits too', () async {
        final app = await loadedApp();
        final notifier = notifierOf(app);
        app.backend.playlists = [
          samplePlaylist(
            version: 4,
            tracks: [samplePlaylistTrack(id: 'only', title: 'Only')],
          ),
        ];

        notifier.dragStarted(0);
        await notifier.catchUp();
        expect(ids(app), [rowA, rowB, rowC]);
        notifier.dragEnded(0);

        expect(ids(app), ['only']);
      });

      test('a drag that nobody ended (the system cancelled it) is over after 30 seconds', () async {
        var now = noon;
        final app = await _start(clock: () => now);
        app.container.listen(playlistDetailProvider(_seed), (_, _) {});
        await app.loaded();
        final notifier = notifierOf(app);

        notifier.dragStarted(0);
        now = noon.add(const Duration(seconds: 29));
        notifier.applySynced([row('early', 'Early', 1000)], 2);
        expect(ids(app), [rowA, rowB, rowC]);

        // Exactly 30 seconds is long enough: the song is not held any more.
        now = noon.add(const Duration(seconds: 30));
        notifier.applySynced([row('late', 'Late', 1000)], 3);

        expect(ids(app), ['late']);
      });

      test('when the list was replaced while the song was held, the drop is ignored', () async {
        final app = await loadedApp();
        final notifier = notifierOf(app);

        notifier.dragStarted(1);
        await notifier.reload();
        notifier.move(1, 0);
        await settle();

        expect(ids(app), [rowA, rowB, rowC]);
        expect(app.backend.reorders, isEmpty);
      });

      test('a conflict that loads the list while the song is held also makes the drop old news', () async {
        final app = await loadedApp();
        final notifier = notifierOf(app);
        app.backend.anotherUserMoves(_seed, rowC, 500.0);
        notifier.move(0, 1);
        notifier.dragStarted(1);
        await settle();
        expect(ids(app), [rowC, rowA, rowB]);

        notifier.move(1, 0);
        await settle();

        // The drop belongs to the old order: nothing was moved or sent.
        expect(ids(app), [rowC, rowA, rowB]);
        expect(app.backend.reorders, hasLength(1));
      });

      test(
        'a move that is not a drag (a screen reader) is never old news',
        () async {
          final app = await loadedApp();
          final notifier = notifierOf(app);
          notifier.dragStarted(1);
          notifier.dragEnded(1);

          notifier.move(2, 0);
          await settle();

          expect(ids(app), [rowC, rowA, rowB]);
          expect(app.backend.reorders, hasLength(1));
        },
      );

      test('the end of a drag that did not start does nothing', () async {
        final app = await loadedApp();
        final before = app.detail().value;

        notifierOf(app).dragEnded(0);
        notifierOf(app).dragEnded(5);

        expect(identical(app.detail().value, before), isTrue);
      });

      test('a page that is closed: the two calls do not break', () async {
        final app = await _start(now: noon);
        final subscription = app.container.listen(
          playlistDetailProvider(_seed),
          (_, _) {},
        );
        await app.loaded();
        final notifier = notifierOf(app);

        subscription.close();
        await pumpEventQueue();
        notifier.dragStarted(0);
        notifier.dragEnded(0);
        await pumpEventQueue();
      });
    });

    group('catchUp', () {
      test(
        'reads the playlist and the people again, with no spinner',
        () async {
          final app = await loadedApp();
          final states = <bool>[];
          app.container.listen(playlistDetailProvider(_seed), (_, next) {
            states.add(next.isLoading);
          });
          app.backend.playlists = [
            samplePlaylist(
              title: 'Renamed',
              tracks: [samplePlaylistTrack(id: 'only', title: 'Only')],
            ),
          ];

          await notifierOf(app).catchUp();

          final detail = app.detail().value!;
          expect(detail.playlist.title, 'Renamed');
          expect(detail.playlist.tracks.map((t) => t.id), ['only']);
          expect(states, isNot(contains(true)));
          expect(app.backend.playlistDetailCalls, 2);
          expect(app.backend.playlistMembersCalls, 2);
        },
      );

      test('the notices stay', () async {
        final app = await loadedApp();
        app.backend.anotherUserMoves(_seed, rowC, 500.0);
        notifierOf(app).move(0, 1);
        await settle();

        await notifierOf(app).catchUp();

        expect(app.detail().value!.conflictAt, noon);
      });

      test('a problem is not told: the page keeps what it has', () async {
        final app = await loadedApp();
        app.backend.playlistDetailAnswer = _serverFails;

        await notifierOf(app).catchUp();

        expect(app.detail().hasValue, isTrue);
        expect(app.detail().hasError, isFalse);
        expect(ids(app), [rowA, rowB, rowC]);
      });

      test('while a move is being saved the songs wait', () async {
        final gate = Completer<void>();
        final backend = FakeAuthBackend()..holdReorders = gate.future;
        final app = await loadedApp(backend: backend);
        notifierOf(app).move(0, 2);
        app.backend.playlists = [
          samplePlaylist(
            version: 3,
            tracks: [samplePlaylistTrack(id: 'only', title: 'Only')],
          ),
        ];

        await notifierOf(app).catchUp();
        expect(ids(app), [rowB, rowC, rowA]);
        gate.complete();
        await settle();

        expect(ids(app), ['only']);
      });

      test('a page that is closed while it reads does not break', () async {
        final gate = Completer<void>();
        final app = await _start(now: noon);
        final subscription = app.container.listen(
          playlistDetailProvider(_seed),
          (_, _) {},
        );
        await app.loaded();
        app.backend.playlistDetailAnswer = (options) async {
          await gate.future;
          return jsonAnswer(jsonEncode(app.backend.playlists.single), 200);
        };
        final reading = notifierOf(app).catchUp();

        subscription.close();
        await pumpEventQueue();
        gate.complete();
        await reading;
        await pumpEventQueue();
      });

      test('the numbers of the backend are the new ones: a move that fails goes back to them', () async {
        final app = await loadedApp();
        app.backend.playlists = [
          samplePlaylist(
            tracks: [
              samplePlaylistTrack(id: rowC, title: 'Strobe', position: 500),
              samplePlaylistTrack(id: rowA, title: 'Resonance', position: 1000),
              samplePlaylistTrack(
                id: rowB,
                title: 'Midnight City',
                position: 2000,
              ),
            ],
          ),
        ];
        await notifierOf(app).catchUp();
        app.backend.reorderAnswer = _serverFails;

        notifierOf(app).move(0, 2);
        await settle();

        expect(ids(app), [rowC, rowA, rowB]);
      });
    });
  });

  group('saveSettings (mini phase 5.14)', () {
    const rowA = '44367cf3-231f-426b-b85d-ef740149aec4';
    final noon = DateTime.utc(2026, 10, 27, 12);

    Future<_App> loadedApp({FakeAuthBackend? backend}) async {
      final app = await _start(backend: backend, now: noon);
      app.container.listen(playlistDetailProvider(_seed), (_, _) {});
      await app.loaded();
      return app;
    }

    PlaylistDetailController notifierOf(_App app) =>
        app.container.read(playlistDetailProvider(_seed).notifier);

    test(
      'sends only what changed, and the editor shows the new settings',
      () async {
        final app = await loadedApp();

        await notifierOf(app).saveSettings(
          const PlaylistChanges(title: 'Renamed', isPublic: false),
        );

        expect(app.backend.patchedPlaylists, [
          {'title': 'Renamed', 'is_public': false},
        ]);
        final playlist = app.detail().value!.playlist;
        expect(playlist.title, 'Renamed');
        expect(playlist.isPublic, isFalse);
        expect(playlist.requiresLicense, isFalse);
        expect(playlist.updatedAt, DateTime.utc(2026, 10, 27, 12, 30));
      },
    );

    test('the songs, the version and the people stay', () async {
      final app = await loadedApp();
      final before = app.detail().value!;

      await notifierOf(app).saveSettings(const PlaylistChanges(title: 'X'));

      final after = app.detail().value!;
      expect(after.playlist.tracks, same(before.playlist.tracks));
      expect(after.playlist.version, before.playlist.version);
      expect(after.members, same(before.members));
      expect(app.backend.playlistDetailCalls, 1);
    });

    test('a song that came by the socket while the call was on its way is not lost', () async {
      final gate = Completer<void>();
      final backend = FakeAuthBackend()
        ..patchPlaylistAnswer = (options) async {
          await gate.future;
          return jsonAnswer(
            jsonEncode(samplePlaylist(title: 'Renamed', myRole: 'OWNER')),
            200,
          );
        };
      final app = await loadedApp(backend: backend);

      final saving = notifierOf(app)
          .saveSettings(const PlaylistChanges(title: 'Renamed'));
      notifierOf(app).applySynced([
        PlaylistTrack(
          id: 'x',
          trackId: 'x',
          title: 'New song',
          artist: 'a',
          position: 500,
        ),
      ], 1);
      gate.complete();
      await saving;

      final playlist = app.detail().value!.playlist;
      expect(playlist.title, 'Renamed');
      expect(playlist.tracks.map((t) => t.id), ['x']);
    });

    test(
      'the Library shows the new title in the same place, without asking again',
      () async {
        final backend = FakeAuthBackend()
          ..playlists = [
            samplePlaylist(id: 'other', title: 'Another one'),
            samplePlaylist(),
          ];
        final app = await loadedApp(backend: backend);
        app.container.listen(playlistsProvider, (_, _) {});
        await app.container.read(playlistsProvider.future);

        await notifierOf(app)
            .saveSettings(const PlaylistChanges(title: 'Renamed'));

        final library = app.container.read(playlistsProvider).value!;
        expect(library.map((p) => p.title), ['Another one', 'Renamed']);
        expect(app.backend.playlistsCalls, 1);
      },
    );

    test('the notices stay', () async {
      final app = await loadedApp();
      app.backend.anotherUserMoves(_seed, rowA, 9000.0);
      notifierOf(app).move(0, 1);
      for (var i = 0; i < 6; i++) {
        await pumpEventQueue();
      }
      expect(app.detail().value!.conflictAt, noon);

      await notifierOf(app).saveSettings(const PlaylistChanges(title: 'X'));

      expect(app.detail().value!.conflictAt, noon);
    });

    test(
      'a refused title is thrown with the sentence, and nothing changes',
      () async {
        final app = await loadedApp();

        await expectLater(
          notifierOf(app).saveSettings(const PlaylistChanges(title: ' ')),
          throwsA(
            isA<ApiException>().having(
              (e) => e.fieldErrors['title'],
              'title',
              'This field may not be blank.',
            ),
          ),
        );

        expect(app.detail().value!.playlist.title, 'Late Night Coding Radio');
      },
    );

    test('a problem of the network is thrown and nothing changes', () async {
      final backend = FakeAuthBackend()..patchPlaylistAnswer = _serverIsOff;
      final app = await loadedApp(backend: backend);

      await expectLater(
        notifierOf(app).saveSettings(const PlaylistChanges(title: 'X')),
        throwsA(isA<ApiException>()),
      );

      expect(app.detail().value!.playlist.title, 'Late Night Coding Radio');
    });

    test(
      'a page that is closed while the backend answers does not break',
      () async {
        final gate = Completer<void>();
        final backend = FakeAuthBackend()
          ..patchPlaylistAnswer = (options) async {
            await gate.future;
            return jsonAnswer(jsonEncode(samplePlaylist(title: 'X')), 200);
          };
        final app = await _start(backend: backend, now: noon);
        final subscription = app.container.listen(
          playlistDetailProvider(_seed),
          (_, _) {},
        );
        await app.loaded();
        final saving = notifierOf(app)
            .saveSettings(const PlaylistChanges(title: 'X'));

        subscription.close();
        await pumpEventQueue();
        gate.complete();
        await saving;
        await pumpEventQueue();
      },
    );
  });

  group('the people (mini phase 5.15)', () {
    const bob = 'f6b3ed2d-f61d-49e6-876f-12e40ce11556';
    const alice = '68b53d36-6477-48ac-b1c1-5bd535e9d10d';

    Future<_App> loadedApp({FakeAuthBackend? backend}) async {
      final app = await _start(backend: backend);
      app.container.listen(playlistDetailProvider(_seed), (_, _) {});
      await app.loaded();
      return app;
    }

    PlaylistDetailController notifierOf(_App app) =>
        app.container.read(playlistDetailProvider(_seed).notifier);

    List<(String, PlaylistRole)> people(_App app) => [
      for (final m in app.detail().value!.members) (m.name, m.role),
    ];

    group('changeRole', () {
      test('sends the role, and the row of the person takes it', () async {
        final app = await loadedApp();

        await notifierOf(app).changeRole(alice, PlaylistRole.viewer);

        expect(app.backend.changedRoles, [
          {'user': alice, 'role': 'VIEWER'},
        ]);
        expect(people(app), [
          ('Bob Dylan', PlaylistRole.owner),
          ('Alice Wonder', PlaylistRole.viewer),
        ]);
      });

      test('the other people, the songs and the count do not change', () async {
        final app = await loadedApp();
        final before = app.detail().value!;

        await notifierOf(app).changeRole(alice, PlaylistRole.viewer);

        final after = app.detail().value!;
        expect(after.members.first, same(before.members.first));
        expect(after.playlist, same(before.playlist));
        expect(app.backend.playlistMembersCalls, 1);
      });

      test('a viewer can become an editor again', () async {
        final app = await loadedApp();
        await notifierOf(app).changeRole(alice, PlaylistRole.viewer);

        await notifierOf(app).changeRole(alice, PlaylistRole.editor);

        expect(people(app).last, ('Alice Wonder', PlaylistRole.editor));
      });

      test(
        'a refusal is thrown with the sentence, and nothing changes',
        () async {
          final app = await loadedApp();

          await expectLater(
            notifierOf(app).changeRole(bob, PlaylistRole.viewer),
            throwsA(
              isA<ApiException>().having(
                (e) => e.message,
                'message',
                'The role of the owner cannot be changed.',
              ),
            ),
          );

          expect(people(app).first, ('Bob Dylan', PlaylistRole.owner));
        },
      );

      test('a problem of the network is thrown and nothing changes', () async {
        final backend = FakeAuthBackend()..changeRoleAnswer = _serverIsOff;
        final app = await loadedApp(backend: backend);

        await expectLater(
          notifierOf(app).changeRole(alice, PlaylistRole.viewer),
          throwsA(isA<ApiException>()),
        );

        expect(people(app).last, ('Alice Wonder', PlaylistRole.editor));
      });

      test(
        'a page that is closed while the backend answers does not break',
        () async {
          final gate = Completer<void>();
          final backend = FakeAuthBackend()
            ..changeRoleAnswer = (options) async {
              await gate.future;
              return jsonAnswer(
                jsonEncode(samplePlaylistMember(user: alice, role: 'VIEWER')),
                200,
              );
            };
          final app = await _start(backend: backend);
          final subscription = app.container.listen(
            playlistDetailProvider(_seed),
            (_, _) {},
          );
          await app.loaded();
          final changing = notifierOf(app)
              .changeRole(alice, PlaylistRole.viewer);

          subscription.close();
          await pumpEventQueue();
          gate.complete();
          await changing;
          await pumpEventQueue();
        },
      );

      test('an answer that comes after the list was loaded again is not put in the new list', () async {
        final gate = Completer<void>();
        final backend = FakeAuthBackend()
          ..changeRoleAnswer = (options) async {
            await gate.future;
            return jsonAnswer(
              jsonEncode(samplePlaylistMember(user: alice, role: 'VIEWER')),
              200,
            );
          };
        final app = await loadedApp(backend: backend);
        final changing = notifierOf(app).changeRole(alice, PlaylistRole.viewer);

        await notifierOf(app).reload();
        gate.complete();
        await changing;

        expect(people(app).last, ('Alice Wonder', PlaylistRole.editor));
      });
    });

    group('removeMember', () {
      test('takes the person out, and the count goes down by one', () async {
        final app = await loadedApp();

        await notifierOf(app).removeMember(alice);

        expect(app.backend.removedMembers, [alice]);
        expect(people(app), [('Bob Dylan', PlaylistRole.owner)]);
        expect(app.detail().value!.playlist.membersCount, 1);
      });

      test('the Library gets the new count', () async {
        final app = await loadedApp();
        app.container.listen(playlistsProvider, (_, _) {});
        await app.container.read(playlistsProvider.future);

        await notifierOf(app).removeMember(alice);

        expect(
          app.container.read(playlistsProvider).value!.single.membersCount,
          1,
        );
        expect(app.backend.playlistsCalls, 1);
      });

      test(
        'a person who was removed first (404) is gone: no problem',
        () async {
          final app = await loadedApp();
          app.backend.playlistMembers = {
            _seed: [samplePlaylistMember()],
          };

          await notifierOf(app).removeMember(alice);

          expect(people(app), [('Bob Dylan', PlaylistRole.owner)]);
        },
      );

      test('a person who is not in the list leaves the count alone', () async {
        final app = await loadedApp();
        final before = app.detail().value!;

        await notifierOf(app).removeMember('nobody');

        expect(app.detail().value!.members, hasLength(2));
        expect(
          app.detail().value!.playlist.membersCount,
          before.playlist.membersCount,
        );
      });

      test(
        'a refusal is thrown with the sentence, and nothing changes',
        () async {
          final app = await loadedApp();

          await expectLater(
            notifierOf(app).removeMember(bob),
            throwsA(
              isA<ApiException>().having(
                (e) => e.message,
                'message',
                'The owner cannot be removed from the playlist.',
              ),
            ),
          );

          expect(people(app), hasLength(2));
        },
      );

      test('a problem of the network is thrown and nothing changes', () async {
        final backend = FakeAuthBackend()..removeMemberAnswer = _serverIsOff;
        final app = await loadedApp(backend: backend);

        await expectLater(
          notifierOf(app).removeMember(alice),
          throwsA(isA<ApiException>()),
        );

        expect(people(app), hasLength(2));
      });

      test(
        'a page that is closed while the backend answers does not break',
        () async {
          final gate = Completer<void>();
          final backend = FakeAuthBackend()
            ..removeMemberAnswer = (options) async {
              await gate.future;
              return jsonAnswer('{"message": "ok"}', 200);
            };
          final app = await _start(backend: backend);
          final subscription = app.container.listen(
            playlistDetailProvider(_seed),
            (_, _) {},
          );
          await app.loaded();
          final removing = notifierOf(app).removeMember(alice);

          subscription.close();
          await pumpEventQueue();
          gate.complete();
          await removing;
          await pumpEventQueue();
        },
      );
    });

    test('withMembers of PlaylistDetail changes only the people', () async {
      final playlist = Playlist.fromAnswer(samplePlaylist())!;
      final detail = PlaylistDetail(
        playlist: playlist,
        members: const [],
        conflictAt: DateTime.utc(2026, 10, 27),
        problem: 'Oops',
      );

      final changed = detail.withMembers([
        PlaylistMember.fromAnswer(samplePlaylistMember())!,
      ]);

      expect(changed.members, hasLength(1));
      expect(changed.playlist, same(playlist));
      expect(changed.conflictAt, DateTime.utc(2026, 10, 27));
      expect(changed.problem, 'Oops');
    });
  });

  group('invite (mini phase 5.16)', () {
    const alice = '68b53d36-6477-48ac-b1c1-5bd535e9d10d';

    Future<_App> loadedApp({FakeAuthBackend? backend}) async {
      final app = await _start(backend: backend);
      app.container.listen(playlistDetailProvider(_seed), (_, _) {});
      await app.loaded();
      return app;
    }

    PlaylistDetailController notifierOf(_App app) =>
        app.container.read(playlistDetailProvider(_seed).notifier);

    List<(String, PlaylistRole)> people(_App app) => [
      for (final m in app.detail().value!.members) (m.name, m.role),
    ];

    test('sends one call for each person, in order, with the role', () async {
      final app = await loadedApp();

      final added = await notifierOf(app)
          .invite(['u-dina', 'u-cara'], PlaylistRole.viewer);

      expect(added, 2);
      expect(app.backend.invitedMembers, [
        {'user_id': 'u-dina', 'role': 'VIEWER', 'playlist': _seed},
        {'user_id': 'u-cara', 'role': 'VIEWER', 'playlist': _seed},
      ]);
    });

    test('the people are read again: the new ones show, in the order of the backend', () async {
      final app = await loadedApp();

      await notifierOf(app).invite(['u-dina', 'u-cara'], PlaylistRole.viewer);

      expect(people(app), [
        ('Bob Dylan', PlaylistRole.owner),
        ('Alice Wonder', PlaylistRole.editor),
        ('dina Lopez', PlaylistRole.viewer),
        ('Cara Nel', PlaylistRole.viewer),
      ]);
      // The first load, and one reading after all the calls (not one after each).
      expect(app.backend.playlistMembersCalls, 2);
      expect(app.backend.playlistDetailCalls, 1);
    });

    test('an editor is added as an editor', () async {
      final app = await loadedApp();

      await notifierOf(app).invite(['u-dina'], PlaylistRole.editor);

      expect(app.backend.invitedMembers.single['role'], 'EDITOR');
      expect(people(app).last, ('dina Lopez', PlaylistRole.editor));
    });

    test(
      'the count of the playlist goes up, and the Library gets it',
      () async {
        final app = await loadedApp();
        app.container.listen(playlistsProvider, (_, _) {});
        await app.container.read(playlistsProvider.future);

        await notifierOf(app).invite(['u-dina', 'u-cara'], PlaylistRole.viewer);

        expect(app.detail().value!.playlist.membersCount, 4);
        expect(
          app.container.read(playlistsProvider).value!.single.membersCount,
          4,
        );
        expect(app.backend.playlistsCalls, 1);
      },
    );

    test('there is no spinner: the data never goes away while the people are read again', () async {
      final app = await loadedApp();
      final states = <AsyncValue<PlaylistDetail>>[];
      app.container.listen(playlistDetailProvider(_seed), (_, next) {
        states.add(next);
      });

      await notifierOf(app).invite(['u-dina'], PlaylistRole.viewer);

      expect(states, isNotEmpty);
      expect(
        states.every((state) => state.hasValue && !state.isLoading),
        isTrue,
      );
    });

    test('the songs, the version and the notices stay as they were', () async {
      final app = await loadedApp();
      final before = app.detail().value!.playlist;

      await notifierOf(app).invite(['u-dina'], PlaylistRole.viewer);

      final after = app.detail().value!.playlist;
      expect(after.tracks, same(before.tracks));
      expect(after.version, before.version);
      expect(after.title, before.title);
    });

    test('nobody to add: no call, no reading, 0', () async {
      final app = await loadedApp();

      final added = await notifierOf(app)
          .invite(const <String>[], PlaylistRole.viewer);

      expect(added, 0);
      expect(app.backend.invitedMembers, isEmpty);
      expect(app.backend.playlistMembersCalls, 1);
    });

    test('a person who is in already shows with the new role', () async {
      final app = await loadedApp();

      await notifierOf(app).invite([alice], PlaylistRole.viewer);

      expect(people(app), [
        ('Bob Dylan', PlaylistRole.owner),
        ('Alice Wonder', PlaylistRole.viewer),
      ]);
      expect(app.detail().value!.playlist.membersCount, 2);
    });

    test('a call that fails: the people before it stay in, and the problem is thrown', () async {
      final app = await loadedApp();

      await expectLater(
        notifierOf(app)
            .invite(['u-dina', 'nobody', 'u-cara'], PlaylistRole.viewer),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.notFound,
          ),
        ),
      );

      // The first person was added; the third was never tried.
      expect(app.backend.invitedMembers.map((body) => body['user_id']), [
        'u-dina',
        'nobody',
      ]);
      expect(people(app).last, ('dina Lopez', PlaylistRole.viewer));
      expect(people(app), hasLength(3));
      expect(app.detail().value!.playlist.membersCount, 3);
    });

    test('a first call that fails: nothing is read again', () async {
      final app = await loadedApp();

      await expectLater(
        notifierOf(app).invite(['nobody'], PlaylistRole.viewer),
        throwsA(isA<ApiException>()),
      );

      expect(app.backend.playlistMembersCalls, 1);
      expect(people(app), hasLength(2));
    });

    test('somebody who is not the owner is refused with the sentence of the backend', () async {
      final backend = FakeAuthBackend()
        ..playlists = [samplePlaylist(myRole: 'EDITOR')];
      final app = await loadedApp(backend: backend);

      await expectLater(
        notifierOf(app).invite(['u-dina'], PlaylistRole.viewer),
        throwsA(
          isA<ApiException>()
              .having((e) => e.kind, 'kind', ApiErrorKind.forbidden)
              .having(
                (e) => e.message,
                'message',
                'Only the playlist creator can invite members.',
              ),
        ),
      );

      expect(people(app), hasLength(2));
    });

    test('a server that is off is thrown, and nothing changes', () async {
      final backend = FakeAuthBackend()..inviteMemberAnswer = _serverIsOff;
      final app = await loadedApp(backend: backend);

      await expectLater(
        notifierOf(app).invite(['u-dina'], PlaylistRole.viewer),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.noNetwork,
          ),
        ),
      );

      expect(people(app), hasLength(2));
    });

    test('people that cannot be read again are not told: the call worked, and the count is given', () async {
      final app = await loadedApp();
      app.backend.playlistMembersAnswer = _serverIsOff;

      final added = await notifierOf(app)
          .invite(['u-dina'], PlaylistRole.viewer);

      expect(added, 1);
      expect(people(app), hasLength(2));
    });

    test(
      'a page that is closed while the backend answers does not break',
      () async {
        final gate = Completer<void>();
        final backend = FakeAuthBackend()
          ..inviteMemberAnswer = (options) async {
            await gate.future;
            return jsonAnswer('{"message": "ok"}', 200);
          };
        final app = await _start(backend: backend);
        final subscription = app.container.listen(
          playlistDetailProvider(_seed),
          (_, _) {},
        );
        await app.loaded();
        final inviting = notifierOf(app)
            .invite(['u-dina'], PlaylistRole.viewer);

        subscription.close();
        await pumpEventQueue();
        gate.complete();
        expect(await inviting, 1);
        await pumpEventQueue();
      },
    );

    test('a reading that comes after the list was loaded again is not put in the new list', () async {
      final app = await loadedApp();
      final late = Completer<void>();
      var calls = 0;
      app.backend.playlistMembersAnswer = (options) async {
        calls++;
        // The first reading waits and has three people; the next ones have the two of the seed.
        if (calls == 1) {
          await late.future;
          return jsonAnswer(
            jsonEncode([
              samplePlaylistMember(),
              samplePlaylistMember(
                user: alice,
                userName: 'Alice Wonder',
                role: 'EDITOR',
              ),
              samplePlaylistMember(
                user: 'u-dina',
                userName: 'dina Lopez',
                role: 'VIEWER',
              ),
            ]),
            200,
          );
        }
        return jsonAnswer(
          jsonEncode([
            samplePlaylistMember(),
            samplePlaylistMember(
              user: alice,
              userName: 'Alice Wonder',
              role: 'EDITOR',
            ),
          ]),
          200,
        );
      };
      final inviting = notifierOf(app).invite(['u-dina'], PlaylistRole.viewer);
      await pumpEventQueue();

      await notifierOf(app).reload();
      late.complete();
      await inviting;

      expect(people(app), hasLength(2));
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
