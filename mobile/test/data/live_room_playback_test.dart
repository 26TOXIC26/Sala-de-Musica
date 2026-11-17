import 'dart:async';
import 'dart:convert';

import 'package:app/core/api/api_client.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:app/data/auth_controller.dart';
import 'package:app/data/auth_session.dart';
import 'package:app/data/live_room_controller.dart';
import 'package:app/data/live_room_playback.dart';
import 'package:app/data/player_controller.dart';
import 'package:app/data/queue_track.dart';
import 'package:app/data/token_store.dart';
import 'package:app/data/track.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_audio_engine.dart';
import '../helpers/fake_auth_backend.dart';
import '../helpers/memory_token_store.dart';
import '../helpers/pump_app.dart';

// What plays in a live room (mini phase 4.19, decision D1): the 30 second preview of the top
// song of the queue starts when the room is loaded, and follows the top song while it plays.

const _alice = AuthSession(accessToken: 'access-1', refreshToken: 'refresh-1');
const _seedId = '1e684429-2d40-4da5-8f23-37ad4b691cf7';

Map<String, Object?> _row(
  String id,
  int score, {
  String? preview,
  String? trackId,
}) => sampleQueueRow(
  id: id,
  trackId: trackId ?? 'deezer-$id',
  title: 'Song $id',
  score: score,
  preview: preview,
);

/// Three songs: A (15) and B (12) with a preview, and C (7) with none.
List<Map<String, Object?>> _queue() => [
  _row('a', 15, preview: 'https://p.test/a.mp3'),
  _row('b', 12, preview: 'https://p.test/b.mp3'),
  _row('c', 7),
];

QueueTrack _q(Map<String, Object?> row) => QueueTrack.fromAnswer(row)!;

class _App {
  _App(this.container, this.backend, this.engine, this.playback);

  final ProviderContainer container;
  final FakeAuthBackend backend;
  final FakeAudioEngine engine;
  ProviderSubscription<void> playback;

  LiveRoomController get room =>
      container.read(liveRoomProvider(_seedId).notifier);
  PlayerController get player =>
      container.read(playerControllerProvider.notifier);
  PlayerState get state => container.read(playerControllerProvider);

  /// Gives a new queue to the room, as the socket does.
  void queue(List<Map<String, Object?>> rows) =>
      room.applyQueue([for (final row in rows) _q(row)]);

  Future<void> settle() => pumpEventQueue();
}

/// Starts the playback of the room, as the page does, and waits for the room to load.
Future<_App> _start({
  List<Map<String, Object?>>? queue,
  FakeAudioEngine? engine,
  Completer<ResponseBody>? hold,
  bool roomFails = false,
  bool roomLoadedFirst = false,
}) async {
  final fake = FakeAuthBackend()..queues[_seedId] = queue ?? _queue();
  if (hold != null) fake.queueAnswer = (options) => hold.future;
  if (roomFails) {
    fake.roomAnswer = (options) async => jsonAnswer('{}', 500);
  }
  final sound = engine ?? FakeAudioEngine();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(await fakePreferences()),
      clientInfoProvider.overrideWithValue(fakeClientInfo),
      httpClientAdapterProvider.overrideWithValue(fake.adapter),
      tokenStoreProvider.overrideWithValue(MemoryTokenStore(_alice)),
      audioEngineProvider.overrideWithValue(sound),
    ],
  );
  addTearDown(container.dispose);
  await container.read(authControllerProvider.future);
  if (roomLoadedFirst) {
    // Somebody else holds the room already, and it is loaded when the playback starts.
    container.listen(liveRoomProvider(_seedId), (_, _) {});
    await container.read(liveRoomProvider(_seedId).future);
  }
  final playback = container.listen(
    liveRoomPlaybackProvider(_seedId),
    (_, _) {},
  );
  final app = _App(container, fake, sound, playback);
  if (hold == null) {
    final giveUp = DateTime.now().add(const Duration(seconds: 3));
    while (container.read(liveRoomProvider(_seedId)).isLoading &&
        DateTime.now().isBefore(giveUp)) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    await app.settle();
  }
  return app;
}

void main() {
  group('the room starts', () {
    test('the top song plays when the room is loaded', () async {
      final app = await _start();

      expect(app.engine.loads, ['https://p.test/a.mp3']);
      expect(app.state.track?.id, 'deezer-a');
      expect(app.state.track?.title, 'Song a');
      expect(app.state.status, PlayStatus.playing);
    });

    test(
      'nothing plays while the room loads, then the top song plays',
      () async {
        final hold = Completer<ResponseBody>();
        final app = await _start(hold: hold);
        await app.settle();
        expect(app.engine.loads, isEmpty);
        expect(app.state.track, isNull);

        hold.complete(jsonAnswer(jsonEncode(_queue()), 200));
        await app.settle();
        await app.settle();

        expect(app.engine.loads, ['https://p.test/a.mp3']);
      },
    );

    test(
      'a top song with no preview starts nothing, and no problem is told',
      () async {
        final app = await _start(
          queue: [
            _row('c', 7),
            _row('a', 3, preview: 'https://p.test/a.mp3'),
          ],
        );

        expect(app.engine.loads, isEmpty);
        expect(app.state.track, isNull);
        expect(app.state.problem, isNull);
      },
    );

    test('an empty queue starts nothing, and a first song that comes later does not start either', () async {
      final app = await _start(queue: []);
      expect(app.engine.loads, isEmpty);

      app.queue([_row('a', 0, preview: 'https://p.test/a.mp3')]);
      await app.settle();

      expect(app.engine.loads, isEmpty);
      expect(app.state.track, isNull);
    });

    test('a room that cannot be loaded starts nothing', () async {
      final app = await _start(roomFails: true);

      expect(app.engine.loads, isEmpty);
      expect(app.state.track, isNull);
    });

    test(
      'a song that the user started is not taken back by a reload',
      () async {
        final engine = FakeAudioEngine();
        final app = await _start(engine: engine);
        // The room played its top song; the user starts another preview, then the room is
        // loaded again by *Try again*: it must not take the music back.
        await app.player.toggle(
          const Track(
            id: 'x',
            title: 'X',
            artist: 'Y',
            previewUrl: 'https://p.test/x.mp3',
          ),
        );
        await app.settle();
        await app.room.reload();
        await app.settle();

        expect(engine.loads, ['https://p.test/a.mp3', 'https://p.test/x.mp3']);
        expect(app.state.track?.id, 'x');
      },
    );

    test('a preview that cannot be loaded (a browser that refuses the sound) is quiet: no problem, nothing plays', () async {
      final engine = FakeAudioEngine()..loadError = 'no network';
      final app = await _start(engine: engine);

      expect(app.state.problem, isNull);
      expect(app.state.track, isNull);
      expect(app.state.status, PlayStatus.idle);
    });

    test('a reload (Try again) does not start the top song again', () async {
      final app = await _start();
      await app.player.pause();
      await app.settle();

      await app.room.reload();
      await app.settle();

      expect(app.engine.loads, hasLength(1));
      expect(app.state.status, PlayStatus.paused);
    });
  });

  group('the room follows the top song', () {
    test(
      'a song that takes the first place replaces the one that plays',
      () async {
        final app = await _start();

        app.queue([
          _row('b', 20, preview: 'https://p.test/b.mp3'),
          _row('a', 15, preview: 'https://p.test/a.mp3'),
        ]);
        await app.settle();

        expect(app.engine.loads, [
          'https://p.test/a.mp3',
          'https://p.test/b.mp3',
        ]);
        expect(app.state.track?.id, 'deezer-b');
        expect(app.state.status, PlayStatus.playing);
      },
    );

    test('also while the old top song is still being fetched', () async {
      final engine = FakeAudioEngine()..loadGate = Completer<void>();
      final app = await _start(engine: engine);
      expect(app.state.status, PlayStatus.loading);

      app.queue([
        _row('b', 20, preview: 'https://p.test/b.mp3'),
        _row('a', 15, preview: 'https://p.test/a.mp3'),
      ]);
      await app.settle();

      expect(engine.loads, ['https://p.test/a.mp3', 'https://p.test/b.mp3']);
      expect(app.state.track?.id, 'deezer-b');
    });

    test('it follows each change: A, then B, then A again', () async {
      final app = await _start();
      final a = _row('a', 15, preview: 'https://p.test/a.mp3');
      final b = _row('b', 12, preview: 'https://p.test/b.mp3');

      app.queue([
        {...b, 'score': 20},
        a,
      ]);
      await app.settle();
      app.queue([
        {...a, 'score': 25},
        {...b, 'score': 20},
      ]);
      await app.settle();

      expect(app.engine.loads, [
        'https://p.test/a.mp3',
        'https://p.test/b.mp3',
        'https://p.test/a.mp3',
      ]);
      expect(app.state.track?.id, 'deezer-a');
    });

    test('a preview that the user paused is left alone', () async {
      final app = await _start();
      await app.player.pause();
      await app.settle();

      app.queue([
        _row('b', 20, preview: 'https://p.test/b.mp3'),
        _row('a', 15, preview: 'https://p.test/a.mp3'),
      ]);
      await app.settle();

      expect(app.engine.loads, hasLength(1));
      expect(app.state.track?.id, 'deezer-a');
      expect(app.state.status, PlayStatus.paused);
    });

    test('a song of another page that plays is left alone', () async {
      final app = await _start();
      await app.player.toggle(
        const Track(
          id: 'x',
          title: 'X',
          artist: 'Y',
          previewUrl: 'https://p.test/x.mp3',
        ),
      );
      await app.settle();

      app.queue([
        _row('b', 20, preview: 'https://p.test/b.mp3'),
        _row('a', 15, preview: 'https://p.test/a.mp3'),
      ]);
      await app.settle();

      expect(app.engine.loads, [
        'https://p.test/a.mp3',
        'https://p.test/x.mp3',
      ]);
      expect(app.state.track?.id, 'x');
    });

    test('a player that was stopped stays stopped', () async {
      final app = await _start();
      await app.player.stop();
      await app.settle();

      app.queue([
        _row('b', 20, preview: 'https://p.test/b.mp3'),
        _row('a', 15, preview: 'https://p.test/a.mp3'),
      ]);
      await app.settle();

      expect(app.engine.loads, hasLength(1));
      expect(app.state.track, isNull);
    });

    test(
      'a new top song with no preview leaves the old preview playing',
      () async {
        final app = await _start();

        app.queue([
          _row('c', 20),
          _row('a', 15, preview: 'https://p.test/a.mp3'),
        ]);
        await app.settle();

        expect(app.engine.loads, hasLength(1));
        expect(app.state.track?.id, 'deezer-a');
        expect(app.state.status, PlayStatus.playing);
      },
    );

    test(
      'the same top song with other scores does not start it again',
      () async {
        final app = await _start();

        app.queue([
          _row('a', 40, preview: 'https://p.test/a.mp3'),
          _row('b', 12, preview: 'https://p.test/b.mp3'),
        ]);
        await app.settle();
        app.queue([_row('a', 41, preview: 'https://p.test/a.mp3')]);
        await app.settle();

        expect(app.engine.loads, hasLength(1));
        expect(app.engine.pauses, 0);
        expect(app.state.status, PlayStatus.playing);
      },
    );

    test(
      'a top song that goes away (an empty queue) changes nothing',
      () async {
        final app = await _start();

        app.queue([]);
        await app.settle();

        expect(app.engine.loads, hasLength(1));
        expect(app.state.track?.id, 'deezer-a');
      },
    );

    test('the preview goes on when the page is closed, and nothing follows any more', () async {
      final app = await _start();

      app.playback.close();
      await app.settle();

      expect(app.engine.stops, 0);
      expect(app.state.status, PlayStatus.playing);
      expect(app.state.track?.id, 'deezer-a');
    });
  });
  test('a room that is loaded already when the playback starts plays its top song at once', () async {
    final app = await _start(roomLoadedFirst: true);

    expect(app.engine.loads, ['https://p.test/a.mp3']);
    expect(app.state.status, PlayStatus.playing);
  });

  group('the room plays next song in queue when track finishes', () {
    test(
      'when top song finishes, the next highest-voted song plays automatically',
      () async {
        final app = await _start();
        expect(app.state.track?.id, 'deezer-a');

        // Top song finishes playing.
        app.engine.finish();
        await app.settle();
        await app.settle();

        // Next highest-voted song (b, score 12) takes its turn.
        expect(app.engine.loads, [
          'https://p.test/a.mp3',
          'https://p.test/b.mp3',
        ]);
        expect(app.state.track?.id, 'deezer-b');
        expect(app.state.status, PlayStatus.playing);
      },
    );

    test('skips tracks without a preview and wraps around to the top when reaching end of queue', () async {
      final app = await _start();
      expect(app.state.track?.id, 'deezer-a');

      // A finishes -> B plays.
      app.engine.finish();
      await app.settle();
      await app.settle();
      expect(app.state.track?.id, 'deezer-b');

      // B finishes -> C has no preview, so it wraps around to A.
      app.engine.finish();
      await app.settle();
      await app.settle();

      expect(app.engine.loads, [
        'https://p.test/a.mp3',
        'https://p.test/b.mp3',
        'https://p.test/a.mp3',
      ]);
      expect(app.state.track?.id, 'deezer-a');
      expect(app.state.status, PlayStatus.playing);
    });

    test(
      'a single song in the queue plays once and does not infinitely loop',
      () async {
        final app = await _start(
          queue: [_row('a', 15, preview: 'https://p.test/a.mp3')],
        );
        expect(app.state.track?.id, 'deezer-a');

        // Track finishes.
        app.engine.finish();
        await app.settle();
        await app.settle();

        // Does not replay because there is only 1 track in the queue.
        expect(app.engine.loads, ['https://p.test/a.mp3']);
        expect(app.state.status, PlayStatus.paused);
      },
    );
  });
}
