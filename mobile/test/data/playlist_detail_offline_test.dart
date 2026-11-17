import 'package:app/data/pending_change.dart';
import 'package:app/data/pending_queue.dart';
import 'package:app/data/playlist.dart';
import 'package:app/data/playlist_detail_controller.dart';
import 'package:app/data/track.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_backend.dart';
import '../helpers/offline_world.dart';

// The editor of a playlist offline (bonus VI.4, *Offline Mode*): a song that is added, taken
// out or moved is kept on the phone and shown at once; the server gets it later.

const _song = Track(
  id: '900',
  title: 'Blinding Lights',
  artist: 'The Weeknd',
  durationSec: 200,
);

// The three songs of the seed playlist, in order.
const _resonance = '44367cf3-231f-426b-b85d-ef740149aec4';
const _midnight = '31d85db2-0639-4edc-863b-329f623c1a43';
const _strobe = '3eddcd93-8c37-495a-8bce-9064163d27d6';

PlaylistDetailController _notifier(OfflineWorld world) =>
    world.container.read(playlistDetailProvider(seedPlaylistId).notifier);

PlaylistDetail _detail(OfflineWorld world) =>
    world.container.read(playlistDetailProvider(seedPlaylistId)).requireValue;

List<String> _titles(OfflineWorld world) => [
  for (final track in _detail(world).playlist.tracks) track.title,
];

/// Opens the editor online (so the phone saves a copy), then the network goes down.
Future<OfflineWorld> _openThenGoOffline({OfflineWorld? world}) async {
  final w = world ?? await startOfflineWorld();
  // A listener keeps the (auto dispose) editor alive, like a page does.
  w.container.listen(playlistDetailProvider(seedPlaylistId), (_, _) {});
  await w.container.read(playlistDetailProvider(seedPlaylistId).future);
  await pumpEventQueue();
  w.network.down = true;
  return w;
}

void main() {
  test('a song added offline shows at the end, waiting to sync, and no problem is thrown', () async {
    final world = await _openThenGoOffline();

    await _notifier(world).addTrack(_song);

    expect(_titles(world), [
      'Resonance',
      'Midnight City',
      'Strobe',
      'Blinding Lights',
    ]);
    final row = _detail(world).playlist.tracks.last;
    expect(row.isPending, isTrue);
    expect(row.id, startsWith(pendingRowPrefix));
    expect(row.trackId, '900');
    expect(row.position, greaterThan(3000));
    // The earlier songs are the server's.
    expect(_detail(world).playlist.tracks.first.isPending, isFalse);

    final queue = world.container.read(pendingQueueProvider);
    expect(queue, hasLength(1));
    expect(queue.single.kind, PendingKind.addTrack);
    expect(queue.single.playlistId, seedPlaylistId);
    expect(queue.single.playlistTitle, 'Late Night Coding Radio');
    expect(queue.single.songTitle, 'Blinding Lights');
    expect(world.backend.addedPlaylistTracks, isEmpty);
  });

  test(
    'a problem that is not the network is still thrown (nothing is kept)',
    () async {
      final world = await startOfflineWorld();
      world.container.listen(playlistDetailProvider(seedPlaylistId), (_, _) {});
      await world.container.read(playlistDetailProvider(seedPlaylistId).future);
      // The playlist has the license and the user may not edit it: the server says 403.
      world.backend.playlists = [
        samplePlaylist(requiresLicense: true, myRole: 'VIEWER'),
      ];

      await expectLater(_notifier(world).addTrack(_song), throwsA(anything));

      expect(world.container.read(pendingQueueProvider), isEmpty);
    },
  );

  test(
    'a song taken out offline is gone at once, and the removal waits',
    () async {
      final world = await _openThenGoOffline();

      await _notifier(world).removeTrack(_midnight);

      expect(_titles(world), ['Resonance', 'Strobe']);
      final queue = world.container.read(pendingQueueProvider);
      expect(queue.single.kind, PendingKind.removeTrack);
      expect(queue.single.rowId, _midnight);
      expect(queue.single.songTitle, 'Midnight City');
      expect(world.backend.removedPlaylistTracks, isEmpty);
    },
  );

  test(
    'a song added offline and taken out again is forgotten: nothing to send',
    () async {
      final world = await _openThenGoOffline();
      await _notifier(world).addTrack(_song);
      final pendingRow = _detail(world).playlist.tracks.last;

      await _notifier(world).removeTrack(pendingRow.id);

      expect(_titles(world), ['Resonance', 'Midnight City', 'Strobe']);
      expect(world.container.read(pendingQueueProvider), isEmpty);
    },
  );

  test('a move offline keeps the new order, and waits with the version that the phone saw', () async {
    final world = await _openThenGoOffline();

    _notifier(world).move(0, 2);
    await pumpEventQueue();

    expect(_titles(world), ['Midnight City', 'Strobe', 'Resonance']);
    final queue = world.container.read(pendingQueueProvider);
    expect(queue, hasLength(1));
    expect(queue.single.kind, PendingKind.reorder);
    expect(queue.single.rowId, _resonance);
    expect(queue.single.previousPosition, 3000);
    expect(queue.single.nextPosition, isNull);
    expect(queue.single.expectedVersion, 1);
    expect(world.backend.reorders, isEmpty);
    // It is not told as a problem: the move is not lost.
    expect(_detail(world).problem, isNull);
  });

  test(
    'a song that waits to be sent cannot be moved: the user is told',
    () async {
      final world = await _openThenGoOffline();
      await _notifier(world).addTrack(_song);

      // The new song is the fourth: drag it to the top.
      _notifier(world).move(3, 0);
      await pumpEventQueue();

      expect(_titles(world).last, 'Blinding Lights');
      expect(_detail(world).problem, contains('waiting to be sent'));
      // Only the add is in the queue.
      expect(world.container.read(pendingQueueProvider).map((c) => c.kind), [
        PendingKind.addTrack,
      ]);
    },
  );

  test('taking out a song removes the moves that waited for it', () async {
    final world = await _openThenGoOffline();
    _notifier(world).move(0, 2);
    await pumpEventQueue();

    await _notifier(world).removeTrack(_resonance);

    expect(world.container.read(pendingQueueProvider).map((c) => c.kind), [
      PendingKind.removeTrack,
    ]);
  });

  test('the editor opened offline, after the app was closed, still shows the waiting changes', () async {
    final first = await _openThenGoOffline();
    await _notifier(first).addTrack(_song);
    await _notifier(first).removeTrack(_strobe);
    _notifier(first).move(0, 1);
    await pumpEventQueue();
    expect(_titles(first), ['Midnight City', 'Resonance', 'Blinding Lights']);

    // The app is closed and opened again, and the server is still out of reach.
    final second = await startOfflineWorld(preferences: first.preferences);
    second.network.down = true;
    second.container.listen(playlistDetailProvider(seedPlaylistId), (_, _) {});
    await second.container.read(playlistDetailProvider(seedPlaylistId).future);

    // It comes from the saved copy, with the three changes on top.
    expect(_titles(second), ['Midnight City', 'Resonance', 'Blinding Lights']);
    expect(_detail(second).playlist.tracks.last.isPending, isTrue);
  });
}
