import 'dart:async';

import 'package:app/core/api/api_client.dart';
import 'package:app/core/offline/server_reachability.dart';
import 'package:app/data/connection_strip.dart';
import 'package:app/data/offline_sync.dart';
import 'package:app/data/pending_change.dart';
import 'package:app/data/pending_queue.dart';
import 'package:app/data/track.dart';
import 'package:app/shared/widgets/sync_problems_card.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_backend.dart';
import '../helpers/fake_room_socket.dart';
import '../helpers/offline_world.dart';

// What the strip at the top of the app says (bonus VI.4, *Offline Mode*): red *You're offline* as long
// as the connection is lost, then green *Back online* for five seconds, and then nothing.

const _five = Duration(seconds: 5);

const _song = Track(id: '9', title: 'Blinding Lights', artist: 'The Weeknd');

PendingChange _change(String id) => PendingChange.add(
  id: id,
  playlistId: seedPlaylistId,
  playlistTitle: 'Late Night Coding Radio',
  track: _song,
  createdAt: DateTime(2026, 11, 17),
);

/// A world where the user is in the app, with the strip provider already alive (it must be there
/// before the connection is lost, to see it come back).
Future<(OfflineWorld, FakeWait)> _start({
  DateTime Function()? now,
  FakeAuthBackend? backend,
}) async {
  final wait = FakeWait();
  final world = await startOfflineWorld(
    now: now,
    backend: backend,
    overrides: [wait.override],
  );
  world.container.read(connectionStripProvider);
  return (world, wait);
}

StripContent? _strip(OfflineWorld world) =>
    world.container.read(connectionStripProvider);

Future<void> _settle() async {
  for (var i = 0; i < 5; i++) {
    await pumpEventQueue();
  }
}

/// Five seconds go by: every countdown of the green strip ends (the first one, made when the
/// connection came back, is old when changes were sent: the sending made a new one).
void _fiveSecondsPass(FakeWait wait) {
  while (wait.waiting(_five) > 0) {
    wait.finish(_five);
  }
}

/// The server cannot be reached any more, and the app finds out with its next call.
Future<void> _loseTheConnection(OfflineWorld world) async {
  world.network.down = true;
  await world.container
      .read(dioProvider)
      .get<Object?>('playlists/')
      .then((_) {}, onError: (_) {});
  await _settle();
}

/// The server answers again, and the app finds out with its next call.
Future<void> _getTheConnectionBack(OfflineWorld world) async {
  world.network.down = false;
  await world.container.read(dioProvider).get<Object?>('playlists/');
  await _settle();
}

void main() {
  test('nothing is said while the connection is good', () async {
    final (world, wait) = await _start();
    await world.container.read(dioProvider).get<Object?>('playlists/');
    await _settle();

    expect(_strip(world), isNull);
    expect(wait.asked, isEmpty);
  });

  group('red: You\'re offline', () {
    test('comes with the first call that gets no answer', () async {
      final (world, _) = await _start();

      await _loseTheConnection(world);

      expect(
        _strip(world),
        const StripContent(StripKind.offline, "You're offline"),
      );
      expect(_strip(world)!.offline, isTrue);
    });

    test('says how many changes wait to be sent', () async {
      final (world, _) = await _start();
      final queue = world.container.read(pendingQueueProvider.notifier);
      await queue.add(_change('a'));
      await _loseTheConnection(world);
      expect(
        _strip(world)!.message,
        "You're offline · 1 change waiting to sync",
      );

      await queue.add(_change('b'));
      await _settle();

      expect(
        _strip(world)!.message,
        "You're offline · 2 changes waiting to sync",
      );
    });

    test('says that the user reads a saved copy', () async {
      final (world, _) = await _start();
      await world.preferences.setString(
        'offline.cache.playlists',
        '{"savedAt":"${DateTime.now().toIso8601String()}","data":[]}',
      );

      await _loseTheConnection(world);

      expect(_strip(world)!.message, "You're offline · showing saved data");
    });

    test(
      'stays as long as the app is offline: no countdown, nothing hides it',
      () async {
        final (world, wait) = await _start();

        await _loseTheConnection(world);
        // Time passes, and the app is still offline (a failed call, again).
        await _loseTheConnection(world);
        await _settle();

        expect(_strip(world)!.offline, isTrue);
        expect(wait.asked, isEmpty);
      },
    );
  });

  group('green: Back online', () {
    test(
      'comes when the connection is back, says so, and goes five seconds later',
      () async {
        final (world, wait) = await _start();
        await _loseTheConnection(world);

        await _getTheConnectionBack(world);

        expect(
          _strip(world),
          const StripContent(StripKind.backOnline, 'Back online'),
        );
        expect(wait.asked, [_five]);

        // Four seconds and a half later it is still there; at five it goes.
        await _settle();
        expect(_strip(world), isNotNull);
        wait.finish(_five);
        await _settle();
        expect(_strip(world), isNull);
      },
    );

    test('goes red again at once when the connection is lost again, and the old countdown does nothing', () async {
      final (world, wait) = await _start();
      await _loseTheConnection(world);
      await _getTheConnectionBack(world);
      expect(_strip(world)!.offline, isFalse);

      await _loseTheConnection(world);
      expect(_strip(world)!.offline, isTrue);

      // The countdown of the green strip ends now: it must not hide the red one.
      wait.finish(_five);
      await _settle();
      expect(_strip(world)!.offline, isTrue);
    });

    test('a new green strip has its own five seconds', () async {
      final (world, wait) = await _start();
      await _loseTheConnection(world);
      await _getTheConnectionBack(world);
      await _loseTheConnection(world);
      await _getTheConnectionBack(world);
      expect(wait.asked, [_five, _five]);

      // The first countdown ends: it is not the current one, so the strip stays.
      wait.finish(_five);
      await _settle();
      expect(_strip(world), isNotNull);

      wait.finish(_five);
      await _settle();
      expect(_strip(world), isNull);
    });

    test('says that the waiting changes are going out, then how many were synced, and goes five seconds after the last one', () async {
      final backend = FakeAuthBackend();
      final (world, wait) = await _start(backend: backend);
      world.container.listen(connectionStripProvider, (_, _) {});
      await world.container
          .read(pendingQueueProvider.notifier)
          .add(_change('a'));
      await _loseTheConnection(world);
      // The server answers again, but it is slow to take the song.
      final gate = Completer<void>();
      backend.addPlaylistTrackAnswer = (options) async {
        await gate.future;
        return jsonAnswer(
          '{"id":"row-1","track_id":"9","title":"Blinding Lights","artist":"The Weeknd",'
          '"album_art_url":null,"preview_audio_url":null,"duration_sec":0,'
          '"position":4000.0,"added_by":null,"added_by_name":null,'
          '"added_at":"2026-11-17T08:00:00Z"}',
          201,
        );
      };

      world.network.down = false;
      await world.container.read(dioProvider).get<Object?>('playlists/');
      await _settle();

      expect(_strip(world)!.message, 'Back online · sending 1 change…');
      // Five seconds go by while it is sending: the strip stays.
      wait.finish(_five);
      await _settle();
      expect(_strip(world)!.message, 'Back online · sending 1 change…');

      gate.complete();
      await _settle();

      expect(_strip(world)!.message, 'Back online · 1 change synced');
      // The sending is over: five more seconds to read it, then nothing.
      expect(wait.asked, hasLength(2));
      wait.finish(_five);
      await _settle();
      expect(_strip(world), isNull);
    });

    test(
      'says how many changes the server did not take, and the card says which',
      () async {
        final backend = FakeAuthBackend()
          ..addPlaylistTrackAnswer = (options) async =>
              jsonAnswer('{"error":"No right to edit."}', 403);
        final (world, wait) = await _start(backend: backend);
        await world.container
            .read(pendingQueueProvider.notifier)
            .add(_change('a'));
        await _loseTheConnection(world);

        await _getTheConnectionBack(world);

        expect(_strip(world)!.message, 'Back online · 1 not applied');
        expect(
          world.container.read(syncProblemsProvider)!.first,
          '1 change could not be applied',
        );

        // The strip goes; the card stays until the user closes it.
        _fiveSecondsPass(wait);
        await _settle();
        expect(_strip(world), isNull);
        expect(world.container.read(syncProblemsProvider), isNotNull);
      },
    );

    test('an old report is not news at the next return', () async {
      // A clock that moves, so a report of the first return is older than the second return.
      var tick = 0;
      DateTime clock() =>
          DateTime(2026, 11, 17, 8).add(Duration(seconds: tick++));
      final (world, wait) = await _start(now: clock);
      await world.container
          .read(pendingQueueProvider.notifier)
          .add(_change('a'));
      await _loseTheConnection(world);
      await _getTheConnectionBack(world);
      expect(_strip(world)!.message, 'Back online · 1 change synced');
      _fiveSecondsPass(wait);
      await _settle();
      expect(_strip(world), isNull);

      // Offline again, nothing to send this time.
      await _loseTheConnection(world);
      await _getTheConnectionBack(world);

      expect(_strip(world)!.message, 'Back online');
    });
  });

  group('the app asks the server by itself while it is offline', () {
    test('it finds the connection back with nobody doing anything', () async {
      final wait = FakeWait();
      final world = await startOfflineWorld(
        probeEvery: const Duration(milliseconds: 30),
        overrides: [wait.override],
      );
      world.container.read(connectionStripProvider);
      await _loseTheConnection(world);
      expect(_strip(world)!.offline, isTrue);

      // Nothing to lose (no change, no saved copy): the strip alone makes it ask.
      world.network.down = false;
      final giveUp = DateTime.now().add(const Duration(seconds: 3));
      while (_strip(world)?.offline != false &&
          DateTime.now().isBefore(giveUp)) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }

      expect(_strip(world)!.message, 'Back online');
    });

    test('with the strip off (the tests) it does not ask when nothing would be lost', () async {
      final world = await startOfflineWorld(
        probeEvery: const Duration(milliseconds: 30),
        overrides: [announceConnectionProvider.overrideWithValue(false)],
      );
      world.container.read(offlineSyncProvider);
      await _loseTheConnection(world);
      final reached = world.network.reached;

      world.network.down = false;
      await Future<void>.delayed(const Duration(milliseconds: 200));

      // The server was there, but nobody asked: the app is still offline.
      expect(world.network.reached, reached);
      expect(world.container.read(serverReachabilityProvider).offline, isTrue);
    });
  });
}
