import 'package:app/core/api/api_exception.dart';
import 'package:app/data/events_repository.dart';
import 'package:app/data/playlists_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_backend.dart';
import '../helpers/offline_world.dart';

// The reads of the Library and of the events answer with the saved copy when the server cannot
// be reached (bonus VI.4, *Offline Mode*).

void main() {
  group('playlists', () {
    test('what the server said is saved, and given again when it cannot be reached', () async {
      final world = await startOfflineWorld();
      final repository = world.container.read(playlistsRepositoryProvider);

      final online = await repository.fetchPlaylists();
      await pumpEventQueue();
      world.network.down = true;
      final offline = await repository.fetchPlaylists();

      expect(offline.map((p) => p.title), online.map((p) => p.title));
      expect(offline.single.tracks, hasLength(3));
      expect(offline.single.tracks.first.title, 'Resonance');
    });

    test('without a saved copy the problem is thrown as before', () async {
      final world = await startOfflineWorld();
      world.network.down = true;

      await expectLater(
        world.container.read(playlistsRepositoryProvider).fetchPlaylists(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.noNetwork,
          ),
        ),
      );
    });

    test('a refusal of the server is never answered with the copy', () async {
      final world = await startOfflineWorld();
      final repository = world.container.read(playlistsRepositoryProvider);
      await repository.fetchPlaylist(seedPlaylistId);
      await pumpEventQueue();

      // The playlist was deleted: the server answers 404, which is an answer.
      world.backend.playlistDetailAnswer = (options) async =>
          jsonAnswer('{"detail":"Not found."}', 404);

      await expectLater(
        repository.fetchPlaylist(seedPlaylistId),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.notFound,
          ),
        ),
      );
    });

    test(
      'a playlist that was never opened comes from the saved list',
      () async {
        final world = await startOfflineWorld();
        final repository = world.container.read(playlistsRepositoryProvider);
        await repository.fetchPlaylists();
        await pumpEventQueue();
        world.network.down = true;

        final playlist = await repository.fetchPlaylist(seedPlaylistId);
        final people = await repository.fetchMembers(seedPlaylistId);

        expect(playlist.title, 'Late Night Coding Radio');
        expect(playlist.tracks, hasLength(3));
        // Its people were never saved: the editor opens without faces.
        expect(people, isEmpty);
      },
    );

    test('a playlist that is nowhere in the copy is a problem', () async {
      final world = await startOfflineWorld();
      final repository = world.container.read(playlistsRepositoryProvider);
      await repository.fetchPlaylists();
      await pumpEventQueue();
      world.network.down = true;

      await expectLater(
        repository.fetchPlaylist('00000000-0000-0000-0000-000000000000'),
        throwsA(isA<ApiException>()),
      );
      await expectLater(
        repository.fetchMembers('00000000-0000-0000-0000-000000000000'),
        throwsA(isA<ApiException>()),
      );
    });

    test('the people that were opened are saved too', () async {
      final world = await startOfflineWorld();
      final repository = world.container.read(playlistsRepositoryProvider);
      final online = await repository.fetchMembers(seedPlaylistId);
      await pumpEventQueue();
      world.network.down = true;

      final offline = await repository.fetchMembers(seedPlaylistId);

      expect(online, isNotEmpty);
      expect(offline.map((m) => m.userId), online.map((m) => m.userId));
    });

    test('a copy of eight days is obsolete and is not given', () async {
      var now = DateTime(2026, 11, 1, 12);
      final world = await startOfflineWorld(now: () => now);
      final repository = world.container.read(playlistsRepositoryProvider);
      await repository.fetchPlaylists();
      await pumpEventQueue();
      world.network.down = true;

      now = now.add(const Duration(days: 8));

      await expectLater(
        repository.fetchPlaylists(),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('events', () {
    test('the events and the invitations come from the copy when the server is out of reach', () async {
      final world = await startOfflineWorld();
      final repository = world.container.read(eventsRepositoryProvider);

      final online = await repository.fetchEvents();
      final invited = await repository.fetchInvitations();
      await pumpEventQueue();
      world.network.down = true;

      final offline = await repository.fetchEvents();
      final offlineInvited = await repository.fetchInvitations();

      expect(online, isNotEmpty);
      expect(offline.map((e) => e.id), online.map((e) => e.id));
      expect(offlineInvited.map((e) => e.id), invited.map((e) => e.id));
    });

    test('without a copy the problem is thrown', () async {
      final world = await startOfflineWorld();
      world.network.down = true;

      await expectLater(
        world.container.read(eventsRepositoryProvider).fetchEvents(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.noNetwork,
          ),
        ),
      );
    });

    test('a live room is never answered with a copy (a vote must be checked by the server)', () async {
      final world = await startOfflineWorld();
      final repository = world.container.read(eventsRepositoryProvider);
      final events = await repository.fetchEvents();
      await repository.fetchQueue(events.first.id);
      await pumpEventQueue();
      world.network.down = true;

      await expectLater(
        repository.fetchQueue(events.first.id),
        throwsA(isA<ApiException>()),
      );
    });
  });
}
