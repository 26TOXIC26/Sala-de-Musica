import 'package:app/core/api/api_client.dart';
import 'package:app/core/offline/offline_cache.dart';
import 'package:app/core/offline/server_reachability.dart';
import 'package:app/data/auth_controller.dart';
import 'package:app/data/offline_sync.dart';
import 'package:app/data/pending_change.dart';
import 'package:app/data/pending_queue.dart';
import 'package:app/data/playlist_detail_controller.dart';
import 'package:app/data/playlists_controller.dart';
import 'package:app/data/track.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_backend.dart';
import '../helpers/offline_world.dart';

// The synchronisation of the offline changes (bonus VI.4, *Offline Mode*): in order, one by
// one, and the server decides what happens to a change that it cannot take.

const _song = Track(
  id: '900',
  title: 'Blinding Lights',
  artist: 'The Weeknd',
  durationSec: 200,
);

const _resonance = '44367cf3-231f-426b-b85d-ef740149aec4';
const _midnight = '31d85db2-0639-4edc-863b-329f623c1a43';
const _strobe = '3eddcd93-8c37-495a-8bce-9064163d27d6';

PlaylistDetailController _editor(OfflineWorld world) =>
    world.container.read(playlistDetailProvider(seedPlaylistId).notifier);

PlaylistDetail _detail(OfflineWorld world) =>
    world.container.read(playlistDetailProvider(seedPlaylistId)).requireValue;

List<String> _titles(OfflineWorld world) => [
  for (final track in _detail(world).playlist.tracks) track.title,
];

/// Lets the answers of the fake network and what they start come through.
Future<void> _settle() async {
  for (var i = 0; i < 5; i++) {
    await pumpEventQueue();
  }
}

/// Opens the editor online, then the network goes down.
Future<OfflineWorld> _editorOffline({DateTime Function()? now}) async {
  final world = await startOfflineWorld(now: now);
  world.container.listen(playlistDetailProvider(seedPlaylistId), (_, _) {});
  await world.container.read(playlistDetailProvider(seedPlaylistId).future);
  await _settle();
  world.network.down = true;
  return world;
}

/// The network is back and the app sends what waits.
Future<void> _comeBack(OfflineWorld world) async {
  world.network.down = false;
  await world.sync.run(refresh: true);
  await _settle();
}

void main() {
  test(
    'everything that waited goes out, in the order the user did it',
    () async {
      final world = await _editorOffline();
      await _editor(world).addTrack(_song);
      _editor(world).move(0, 1);
      await _settle();
      await _editor(world).removeTrack(_strobe);
      expect(world.container.read(pendingQueueProvider), hasLength(3));

      await _comeBack(world);

      expect(world.container.read(pendingQueueProvider), isEmpty);
      expect(
        world.backend.addedPlaylistTracks.single['title'],
        'Blinding Lights',
      );
      expect(world.backend.reorders.single['track_id'], _resonance);
      expect(world.backend.reorders.single['expected_version'], 1);
      expect(world.backend.removedPlaylistTracks, [_strobe]);
      final report = world.syncState.report!;
      expect(report.sent, 3);
      expect(report.clean, isTrue);
      // The editor read the server again: the song is a real row now.
      expect(_titles(world), ['Midnight City', 'Resonance', 'Blinding Lights']);
      expect(_detail(world).playlist.tracks.any((t) => t.isPending), isFalse);
    },
  );

  test(
    'a song that somebody removed first is gone, which is what the user wanted',
    () async {
      final world = await _editorOffline();
      await _editor(world).removeTrack(_midnight);
      world.backend.removePlaylistTrackAnswer = (options) async =>
          jsonAnswer('{"detail":"Not found."}', 404);

      await _comeBack(world);

      expect(world.container.read(pendingQueueProvider), isEmpty);
      final report = world.syncState.report!;
      expect(report.sent, 1);
      expect(report.problems, isEmpty);
    },
  );

  test('a song that the user may not add any more is dropped, and the user is told why', () async {
    final world = await _editorOffline();
    await _editor(world).addTrack(_song);
    world.backend.addPlaylistTrackAnswer = (options) async => jsonAnswer(
      '{"error":"You do not have editor permissions for this licensed playlist."}',
      403,
    );

    await _comeBack(world);

    expect(world.container.read(pendingQueueProvider), isEmpty);
    final report = world.syncState.report!;
    expect(report.sent, 0);
    expect(report.problems, hasLength(1));
    expect(report.problems.single, contains('“Blinding Lights”'));
    expect(report.problems.single, contains('“Late Night Coding Radio”'));
    expect(
      report.problems.single,
      contains(
        'You do not have editor permissions for this licensed playlist.',
      ),
    );
  });

  group('a conflict: somebody moved a song while this phone was offline', () {
    test('the order of the other person wins, and the user is told', () async {
      final world = await _editorOffline();
      _editor(world).move(0, 2);
      await _settle();
      expect(_titles(world), ['Midnight City', 'Strobe', 'Resonance']);

      // Meanwhile somebody else put Strobe first: the version of the order changed.
      world.backend.anotherUserMoves(seedPlaylistId, _strobe, 500);
      await _comeBack(world);

      expect(world.container.read(pendingQueueProvider), isEmpty);
      expect(world.syncState.conflicted, {seedPlaylistId});
      expect(
        world.syncState.report!.problems.single,
        'The order of “Late Night Coding Radio” changed while you were offline, '
        'so your move was not applied.',
      );
      // The editor shows the order of the server, and the card of the conflict.
      expect(_titles(world), ['Strobe', 'Resonance', 'Midnight City']);
      expect(_detail(world).conflictAt, isNotNull);
    });

    test('every move of that playlist is dropped, and said once', () async {
      final world = await _editorOffline();
      _editor(world).move(0, 2);
      await _settle();
      _editor(world).move(0, 1);
      await _settle();
      expect(world.container.read(pendingQueueProvider), hasLength(2));

      world.backend.anotherUserMoves(seedPlaylistId, _strobe, 500);
      await _comeBack(world);

      expect(world.container.read(pendingQueueProvider), isEmpty);
      // Only the first move reached the server (and got the 409): the second was not sent.
      expect(world.backend.reorders, hasLength(1));
      expect(
        world.syncState.report!.problems.single,
        contains('your 2 moves were not applied'),
      );
    });

    test('the moves of this phone go out one after the other when nobody else moved', () async {
      final world = await _editorOffline();
      _editor(world).move(0, 2);
      await _settle();
      _editor(world).move(0, 1);
      await _settle();

      await _comeBack(world);

      // The second move was sent with the version that the first one gave.
      expect(world.backend.reorders.map((body) => body['expected_version']), [
        1,
        2,
      ]);
      expect(world.syncState.report!.sent, 2);
      expect(world.syncState.conflicted, isEmpty);
    });
  });

  test('a network that drops in the middle keeps the rest of the changes for later', () async {
    final world = await _editorOffline();
    await _editor(world).addTrack(_song);
    await _editor(world).removeTrack(_strobe);
    // The questions that the failed calls started are answered (no network) before it comes back.
    await _settle();
    // The network comes back for one call, then goes again.
    world.network
      ..down = false
      ..reached = 0
      ..goesDownAfter = 1;

    await world.sync.run();
    await _settle();

    // The add went out, the removal waits (and so would everything behind it).
    expect(world.backend.addedPlaylistTracks, hasLength(1));
    expect(world.backend.removedPlaylistTracks, isEmpty);
    final queue = world.container.read(pendingQueueProvider);
    expect(queue, hasLength(1));
    expect(queue.single.rowId, _strobe);
    expect(world.syncState.report!.problems, isEmpty);
    // The pages are not told to read the server: it cannot be reached.
    expect(world.syncState.epoch, 0);

    // Later the network is back, and the rest goes out.
    world.network
      ..goesDownAfter = null
      ..down = false;
    await world.sync.run();
    await _settle();
    expect(world.backend.removedPlaylistTracks, [_strobe]);
    expect(world.container.read(pendingQueueProvider), isEmpty);
  });

  test(
    'a server that is busy or broken does not make the user lose a change',
    () async {
      final world = await _editorOffline();
      await _editor(world).addTrack(_song);
      world.backend.addPlaylistTrackAnswer = (options) async =>
          jsonAnswer('{"detail":"boom"}', 500);

      await _comeBack(world);

      expect(world.container.read(pendingQueueProvider), hasLength(1));
      expect(world.syncState.report, isNull);
    },
  );

  test('the first call that is answered after a time offline sends the changes by itself', () async {
    final world = await _editorOffline();
    await _editor(world).addTrack(_song);
    // One more call fails, so the app knows that it is offline.
    await world.container
        .read(dioProvider)
        .get<Object?>('playlists/')
        .then((_) {}, onError: (_) {});
    expect(world.container.read(serverReachabilityProvider).offline, isTrue);

    world.network.down = false;
    // The user does something that reaches the server: nobody calls the synchronisation.
    await world.container.read(dioProvider).get<Object?>('playlists/');
    await _settle();

    expect(world.container.read(serverReachabilityProvider).online, isTrue);
    expect(world.backend.addedPlaylistTracks, hasLength(1));
    expect(world.container.read(pendingQueueProvider), isEmpty);
  });

  test(
    'while offline with something to lose, the app asks the server by itself',
    () async {
      final world = await startOfflineWorld(
        probeEvery: const Duration(milliseconds: 30),
      );
      world.container.listen(playlistDetailProvider(seedPlaylistId), (_, _) {});
      await world.container.read(playlistDetailProvider(seedPlaylistId).future);
      await _settle();
      world.container.read(offlineSyncProvider);
      world.network.down = true;
      await _editor(world).addTrack(_song);
      expect(world.container.read(pendingQueueProvider), hasLength(1));
      // The question that the failed call started finds no answer: the app is offline now.
      await _settle();
      expect(world.container.read(serverReachabilityProvider).offline, isTrue);

      // The network comes back. Nobody does anything: the app finds out and sends.
      world.network.down = false;
      final giveUp = DateTime.now().add(const Duration(seconds: 3));
      while (world.container.read(pendingQueueProvider).isNotEmpty &&
          DateTime.now().isBefore(giveUp)) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }

      expect(world.container.read(pendingQueueProvider), isEmpty);
      expect(world.backend.addedPlaylistTracks, hasLength(1));
    },
  );

  test('a call that failed alone while the server is there: the change goes out by itself, not at the next time offline', () async {
    final world = await startOfflineWorld(
      probeEvery: const Duration(milliseconds: 30),
    );
    world.container.listen(playlistDetailProvider(seedPlaylistId), (_, _) {});
    await world.container.read(playlistDetailProvider(seedPlaylistId).future);
    await _settle();
    world.container.read(offlineSyncProvider);
    // One call is refused (a browser that blinked) and the server is there for everything else.
    world.backend.addPlaylistTrackAnswer = (options) async {
      world.backend.addPlaylistTrackAnswer = null;
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'one call that failed alone',
      );
    };

    await _editor(world).addTrack(_song);
    await _settle();
    // The change waits, and the app is not offline: the server answered the question.
    expect(world.container.read(serverReachabilityProvider).online, isTrue);

    final giveUp = DateTime.now().add(const Duration(seconds: 3));
    while (world.container.read(pendingQueueProvider).isNotEmpty &&
        DateTime.now().isBefore(giveUp)) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }

    expect(world.container.read(pendingQueueProvider), isEmpty);
    // The fake counts every call that reached it: the one that failed alone, and the one that went
    // out by itself.
    expect(world.backend.addedPlaylistTracks, hasLength(2));
  });

  test('a server that is busy keeps the change, and it goes out by itself when the server is well again', () async {
    final world = await startOfflineWorld(
      probeEvery: const Duration(milliseconds: 30),
    );
    world.container.listen(playlistDetailProvider(seedPlaylistId), (_, _) {});
    await world.container.read(playlistDetailProvider(seedPlaylistId).future);
    await _settle();
    world.container.read(offlineSyncProvider);
    world.network.down = true;
    await _editor(world).addTrack(_song);
    await _settle();
    world.backend.addPlaylistTrackAnswer = (options) async =>
        jsonAnswer('{"detail":"boom"}', 500);
    await _comeBack(world);
    expect(world.container.read(pendingQueueProvider), hasLength(1));
    // The server said 500 (once, or more: the app tries again every few milliseconds in this test).
    final failedTries = world.backend.addedPlaylistTracks.length;
    expect(failedTries, greaterThanOrEqualTo(1));

    // The server is well again. Nobody does anything.
    world.backend.addPlaylistTrackAnswer = null;
    final giveUp = DateTime.now().add(const Duration(seconds: 3));
    while (world.container.read(pendingQueueProvider).isNotEmpty &&
        DateTime.now().isBefore(giveUp)) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }

    expect(world.container.read(pendingQueueProvider), isEmpty);
    // One more call went out, and it was taken: the change is not sent twice.
    expect(world.backend.addedPlaylistTracks, hasLength(failedTries + 1));
  });

  test('the Library does not stay on an obsolete copy: it reads the server when it is back', () async {
    final world = await startOfflineWorld();
    world.container.listen(playlistsProvider, (_, _) {});
    final before = await world.container.read(playlistsProvider.future);
    expect(before.single.title, 'Late Night Coding Radio');
    await _settle();
    world.network.down = true;
    // Offline, the page shows the saved copy (a reload still answers).
    await world.container.read(playlistsProvider.notifier).reload();
    expect(
      world.container.read(playlistsProvider).value!.single.title,
      'Late Night Coding Radio',
    );

    // Meanwhile somebody renames the playlist on the server.
    world.backend.playlists = [samplePlaylist(title: 'Renamed by Bob')];
    await _comeBack(world);

    expect(
      world.container.read(playlistsProvider).value!.single.title,
      'Renamed by Bob',
    );
  });

  test('log out forgets the saved copy and the waiting changes (the next user must not see them)', () async {
    final world = await _editorOffline();
    await _editor(world).addTrack(_song);
    expect(world.container.read(offlineCacheProvider).hasData, isTrue);
    expect(world.container.read(pendingQueueProvider), isNotEmpty);

    await world.container.read(authControllerProvider.notifier).signOut();

    expect(world.container.read(offlineCacheProvider).hasData, isFalse);
    expect(world.container.read(pendingQueueProvider), isEmpty);
  });

  test('nothing is sent when nobody is logged in', () async {
    final world = await startOfflineWorld();
    await world.container.read(authControllerProvider.notifier).signOut();
    await world.container
        .read(pendingQueueProvider.notifier)
        .add(
          PendingChange.add(
            id: 'left-over',
            playlistId: seedPlaylistId,
            playlistTitle: 'Late Night Coding Radio',
            track: _song,
            createdAt: DateTime(2026, 11, 17),
          ),
        );

    await world.sync.run(refresh: true);
    await _settle();

    expect(world.backend.addedPlaylistTracks, isEmpty);
    expect(world.container.read(pendingQueueProvider), hasLength(1));
  });
}
