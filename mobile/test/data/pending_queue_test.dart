import 'package:app/data/pending_change.dart';
import 'package:app/data/pending_queue.dart';
import 'package:app/data/track.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/offline_world.dart';

// The changes that the user made offline and that wait on the phone (bonus VI.4).

const _song = Track(
  id: '900',
  title: 'Blinding Lights',
  artist: 'The Weeknd',
  durationSec: 200,
);

PendingChange _add(String id) => PendingChange.add(
  id: id,
  playlistId: 'p1',
  playlistTitle: 'Gym',
  track: _song,
  createdAt: DateTime(2026, 11, 17, 8),
);

PendingChange _remove(String id, String rowId) => PendingChange.remove(
  id: id,
  playlistId: 'p1',
  playlistTitle: 'Gym',
  songTitle: 'Strobe',
  rowId: rowId,
  createdAt: DateTime(2026, 11, 17, 8, 1),
);

void main() {
  test('the queue starts empty', () async {
    final world = await startOfflineWorld();
    expect(world.container.read(pendingQueueProvider), isEmpty);
  });

  test('changes keep their order, and a change can be taken out', () async {
    final world = await startOfflineWorld();
    final queue = world.container.read(pendingQueueProvider.notifier);

    await queue.add(_add('a'));
    await queue.add(_remove('b', 'row-1'));
    await queue.add(_add('c'));
    await queue.remove('b');

    expect(
      [
        for (final change in world.container.read(pendingQueueProvider))
          change.id,
      ],
      ['a', 'c'],
    );
  });

  test('removeWhere takes out every change that matches', () async {
    final world = await startOfflineWorld();
    final queue = world.container.read(pendingQueueProvider.notifier);
    await queue.add(_add('a'));
    await queue.add(_remove('b', 'row-1'));
    await queue.add(_remove('c', 'row-2'));

    await queue.removeWhere((change) => change.kind == PendingKind.removeTrack);

    expect(
      [
        for (final change in world.container.read(pendingQueueProvider))
          change.id,
      ],
      ['a'],
    );
  });

  test('the changes survive a closed app (they are on the phone)', () async {
    final first = await startOfflineWorld();
    final queue = first.container.read(pendingQueueProvider.notifier);
    await queue.add(_add('a'));
    await queue.add(
      PendingChange.reorder(
        id: 'b',
        playlistId: 'p1',
        playlistTitle: 'Gym',
        songTitle: 'Strobe',
        rowId: 'row-3',
        previousPosition: 1000,
        nextPosition: null,
        expectedVersion: 4,
        createdAt: DateTime(2026, 11, 17, 8, 2),
      ),
    );

    // A second start of the app, with the same preferences.
    final second = await startOfflineWorld(preferences: first.preferences);
    final back = second.container.read(pendingQueueProvider);

    expect(back, hasLength(2));
    expect(back[0].kind, PendingKind.addTrack);
    expect(back[0].track.title, 'Blinding Lights');
    expect(back[0].track.durationSec, 200);
    expect(back[0].playlistTitle, 'Gym');
    expect(back[1].kind, PendingKind.reorder);
    expect(back[1].rowId, 'row-3');
    expect(back[1].previousPosition, 1000);
    expect(back[1].nextPosition, isNull);
    expect(back[1].expectedVersion, 4);
  });

  test('clear forgets everything, also on the phone', () async {
    final first = await startOfflineWorld();
    final queue = first.container.read(pendingQueueProvider.notifier);
    await queue.add(_add('a'));

    await queue.clear();

    expect(first.container.read(pendingQueueProvider), isEmpty);
    expect(first.preferences.getString(pendingQueueKey), isNull);
  });

  test('a saved queue that is broken is dropped, and the app starts', () async {
    final world = await startOfflineWorld(
      preferences: await _preferencesWith('{{{ not json'),
    );
    expect(world.container.read(pendingQueueProvider), isEmpty);

    final partly = await startOfflineWorld(
      preferences: await _preferencesWith(
        '[{"id":"a"}, 7, {"id":"b","kind":"addTrack","playlistId":"p","createdAt":"2026-11-17T08:00:00.000","data":{"id":"1","title":"T","artist":"A"}}]',
      ),
    );
    // The two broken rows are gone, the good one is kept.
    expect(
      [
        for (final change in partly.container.read(pendingQueueProvider))
          change.id,
      ],
      ['b'],
    );
  });

  test('two keys made in the same moment are different', () async {
    final world = await startOfflineWorld(now: () => DateTime(2026, 11, 17));
    final queue = world.container.read(pendingQueueProvider.notifier);
    expect(queue.newId(), isNot(queue.newId()));
  });
}

Future<dynamic> _preferencesWith(String queue) async {
  final preferences = await startOfflineWorld();
  await preferences.preferences.setString(pendingQueueKey, queue);
  return preferences.preferences;
}
