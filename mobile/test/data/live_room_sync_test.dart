import 'dart:async';

import 'package:app/data/live_room_sync.dart';
import 'package:app/data/player_controller.dart';
import 'package:app/data/room_playback.dart';
import 'package:app/data/room_playback_controller.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_audio_engine.dart';
import '../helpers/fake_auth_backend.dart';
import '../helpers/offline_world.dart';

// The clock of a live room, and the phone that follows it (2026-11-18): everybody in a room hears the same song
// at the same moment. The backend says which song plays and since when; the phone plays it from that second,
// on the clock of the server, and nobody can stop it. The audio engine and the time are fakes.

const _eventId = '1e684429-2d40-4da5-8f23-37ad4b691cf7';

/// The time of the phone, and of the server: the test moves it.
class _Time {
  DateTime now = DateTime.utc(2026, 11, 20, 17);

  int get ms => now.millisecondsSinceEpoch;

  void pass(Duration time) => now = now.add(time);
}

Map<String, Object?> _song(String id) => sampleQueueRow(
  id: id,
  trackId: 'deezer-$id',
  title: 'Song $id',
  preview: 'https://p.test/$id.mp3',
);

class _Sync {
  _Sync(this.world, this.engine, this.time);

  final OfflineWorld world;
  final FakeAudioEngine engine;
  final _Time time;

  ProviderContainer get container => world.container;
  FakeAuthBackend get backend => world.backend;
  PlayerState get player => container.read(playerControllerProvider);
  RoomPlayback? get clock => container.read(roomPlaybackProvider(_eventId));
  RoomPlaybackController get controller =>
      container.read(roomPlaybackProvider(_eventId).notifier);
  LiveRoomSync get sync =>
      container.read(liveRoomSyncProvider(_eventId).notifier);

  late ProviderSubscription<String?> _problemSubscription;
  late ProviderSubscription<Object?> _clockSubscription;
  late ProviderSubscription<void> _syncSubscription;

  /// A page of the room: it watches the clock and the sync.
  void open() {
    // (The page listens to the problem first: a provider with no listener is gone at once.)
    _problemSubscription = container.listen(
      roomClockProblemProvider(_eventId),
      (_, _) {},
    );
    _clockSubscription = container.listen(
      roomPlaybackProvider(_eventId),
      (_, _) {},
    );
    _syncSubscription = container.listen(
      liveRoomSyncProvider(_eventId),
      (_, _) {},
    );
  }

  /// The page is closed: the user left the room.
  void leave() {
    _syncSubscription.close();
    _clockSubscription.close();
    _problemSubscription.close();
  }

  /// What the page would tell about the clock of the room now (`null`: nothing).
  String? get problem => container.read(roomClockProblemProvider(_eventId));

  /// What the server says now, as a message of the socket: the song [id] plays, since [ago] before the time
  /// of the test.
  RoomPlayback says(
    String id, {
    Duration ago = Duration.zero,
    String status = 'LIVE',
  }) {
    final row = status == 'LIVE'
        ? playbackRow(
            track: _song(id),
            serverTime: time.ms,
            startedAt: time.ms - ago.inMilliseconds,
          )
        : playbackRow(status: status, serverTime: time.ms);
    final playback = RoomPlayback.fromAnswer(row)!;
    controller.apply(playback);
    return playback;
  }

  Future<void> settle() async {
    for (var i = 0; i < 4; i++) {
      await pumpEventQueue();
    }
  }
}

Future<_Sync> _start({bool openNow = true, FakeAuthBackend? given}) async {
  final time = _Time();
  final engine = FakeAudioEngine();
  // The room of the backend is live and has no song to play yet, at the time of the test.
  final backend = given ?? FakeAuthBackend()
    ..playbacks[_eventId] = playbackRow(serverTime: time.ms);
  final world = await startOfflineWorld(
    now: () => time.now,
    backend: backend,
    overrides: [
      audioEngineProvider.overrideWithValue(engine),
      // The test looks at the phone by hand (`watchOver`): the timer never fires.
      liveRoomWatchIntervalProvider.overrideWithValue(const Duration(days: 1)),
    ],
  );
  final sync = _Sync(world, engine, time);
  if (openNow) {
    sync.open();
    await sync.settle();
  }
  return sync;
}

void main() {
  group('the clock of the room', () {
    test('nothing is known before the first answer, and the backend is asked at once', () async {
      final app = await _start();

      expect(app.backend.playbackCalls, 1);
      // The room of the fake backend is live and has no song to play.
      expect(app.clock!.status, RoomStatus.live);
      expect(app.clock!.track, isNull);
    });

    test('the first answer is the one of the backend', () async {
      final time = _Time();
      final backend = FakeAuthBackend()
        ..playbacks[_eventId] = playbackRow(
          track: _song('a'),
          serverTime: time.ms,
          startedAt: time.ms - 5000,
        );
      final world = await startOfflineWorld(
        now: () => time.now,
        backend: backend,
        overrides: [
          audioEngineProvider.overrideWithValue(FakeAudioEngine()),
          liveRoomWatchIntervalProvider.overrideWithValue(
            const Duration(days: 1),
          ),
        ],
      );
      world.container.listen(roomPlaybackProvider(_eventId), (_, _) {});
      await pumpEventQueue();
      await pumpEventQueue();

      final clock = world.container.read(roomPlaybackProvider(_eventId));
      expect(clock!.track!.title, 'Song a');
      expect(clock.positionMs, 5000);
    });

    test('an answer teaches the phone the clock of the server', () async {
      final app = await _start();
      final clock = app.container.read(serverClockProvider);

      // The server is 3 seconds ahead of the phone.
      app.controller.apply(
        RoomPlayback(status: RoomStatus.live, serverTimeMs: app.time.ms + 3000),
      );

      expect(clock.differenceMs, 3000);
      expect(clock.nowMs(), app.time.ms + 3000);
    });

    test('the pong of the socket teaches it too', () async {
      final app = await _start();

      app.controller.observeServerTime(app.time.ms - 2000);

      // The quickest message wins: the first answer of the backend said 0, which is more than -2000.
      expect(app.container.read(serverClockProvider).differenceMs, 0);
      app.controller.observeServerTime(app.time.ms + 700);
      expect(app.container.read(serverClockProvider).differenceMs, 700);
    });

    test(
      'an answer that is older than the one that the phone has is dropped',
      () async {
        final app = await _start();
        app.says('a');
        app.time.pass(const Duration(seconds: 5));
        final newer = app.says('b');

        // A slow message (from the call, say) that was written before: it does not replace the newer one.
        app.controller.apply(
          RoomPlayback.fromAnswer(
            playbackRow(
              track: _song('a'),
              serverTime: app.time.ms - 4000,
              startedAt: app.time.ms - 4000,
            ),
          )!,
        );

        expect(app.clock, newer);
      },
    );

    test('a problem of the backend is not told: nothing changes', () async {
      final time = _Time();
      final backend = FakeAuthBackend()
        ..playbackAnswer = (options) async =>
            throw DioException.connectionError(
              requestOptions: options,
              reason: 'no network',
            );
      final world = await startOfflineWorld(
        now: () => time.now,
        backend: backend,
      );
      world.container.listen(roomPlaybackProvider(_eventId), (_, _) {});
      await pumpEventQueue();

      expect(world.container.read(roomPlaybackProvider(_eventId)), isNull);
    });
  });

  group('the phone follows the clock', () {
    test(
      'it plays the song that the clock gives, from the place of the clock',
      () async {
        final app = await _start();

        app.says('a', ago: const Duration(seconds: 12));
        await app.settle();

        expect(app.engine.loads, ['https://p.test/a.mp3']);
        expect(app.engine.seeks, [const Duration(seconds: 12)]);
        expect(app.engine.isPlaying, isTrue);
        expect(app.player.track!.title, 'Song a');
        expect(app.player.synced, isTrue);
      },
    );

    test(
      'a song that starts now starts from the beginning (no seek)',
      () async {
        final app = await _start();

        app.says('a');
        await app.settle();

        expect(app.engine.loads, ['https://p.test/a.mp3']);
        expect(app.engine.seeks, isEmpty);
      },
    );

    test('the place is read after the loading: a slow network does not make the phone late', () async {
      final app = await _start();
      app.engine.loadGate = Completer<void>();

      app.says('a', ago: const Duration(seconds: 2));
      await app.settle();
      // The song takes 3 seconds to load: when it is there, the clock is at 5 seconds.
      app.time.pass(const Duration(seconds: 3));
      app.engine.loadGate!.complete();
      await app.settle();

      expect(app.engine.seeks, [const Duration(seconds: 5)]);
    });

    test('the same message twice does not start the song twice', () async {
      final app = await _start();
      final playback = app.says('a');
      await app.settle();

      // The socket and the call may both say it.
      app.time.pass(const Duration(seconds: 1));
      app.controller.apply(
        RoomPlayback.fromAnswer(
          playbackRow(
            track: _song('a'),
            serverTime: app.time.ms,
            startedAt: playback.startedAtMs,
          ),
        )!,
      );
      await app.settle();

      expect(app.engine.loads, ['https://p.test/a.mp3']);
    });

    test('when the song ends the next one takes its place', () async {
      final app = await _start();
      app.says('a');
      await app.settle();

      app.time.pass(const Duration(seconds: 30));
      app.says('b');
      await app.settle();

      expect(app.engine.loads, [
        'https://p.test/a.mp3',
        'https://p.test/b.mp3',
      ]);
      expect(app.player.track!.title, 'Song b');
    });

    test('a room that did not start, or that is over, plays nothing and frees the player', () async {
      for (final status in ['UPCOMING', 'ENDED']) {
        final app = await _start();
        app.says('a');
        await app.settle();
        expect(app.engine.isPlaying, isTrue);

        app.time.pass(const Duration(seconds: 1));
        app.says('a', status: status);
        await app.settle();

        expect(app.engine.stops, greaterThan(0), reason: status);
        expect(app.player.track, isNull, reason: status);
        expect(app.player.synced, isFalse, reason: status);
      }
    });

    test('leaving the room stops its sound', () async {
      final app = await _start();
      app.says('a');
      await app.settle();

      app.leave();
      await app.settle();

      expect(app.engine.stops, greaterThan(0));
      expect(app.player.track, isNull);
      expect(app.player.synced, isFalse);
    });

    test('an answer that is already old (the phone slept) plays nothing: the phone asks what plays now', () async {
      final app = await _start();
      final asked = app.backend.playbackCalls;

      // The song of this answer ended 10 seconds ago.
      app.says('a', ago: const Duration(seconds: 40));
      await app.settle();

      expect(app.engine.loads, isEmpty);
      expect(app.backend.playbackCalls, asked + 1);
    });
  });

  group('nobody can stop it', () {
    test('a pause, a move, a stop and another song do nothing while the room plays', () async {
      final app = await _start();
      app.says('a');
      await app.settle();

      final player = app.container.read(playerControllerProvider.notifier);
      await player.pause();
      await player.seek(const Duration(seconds: 3));
      await player.stop();

      expect(app.engine.pauses, 0);
      expect(app.engine.stops, 0);
      expect(app.player.track!.title, 'Song a');
    });

    test('something else that paused the sound (the browser, another app) is played again', () async {
      final app = await _start();
      app.says('a');
      await app.settle();
      app.engine.emitPosition(Duration.zero);
      await app.engine.pause();
      await app.settle();
      expect(app.player.status, PlayStatus.paused);
      final plays = app.engine.plays;

      app.sync.watchOver();
      await app.settle();

      expect(app.engine.plays, plays + 1);
      expect(app.player.status, PlayStatus.playing);
    });

    test('a preview that reached its end before the song of the room did stays quiet', () async {
      final app = await _start();
      app.says('a');
      await app.settle();
      final plays = app.engine.plays;

      // A preview of 20 seconds, say: the room goes on for 10 seconds more.
      app.engine.finish();
      await app.settle();
      app.time.pass(const Duration(seconds: 25));
      app.sync.watchOver();
      await app.settle();

      expect(app.engine.plays, plays);
    });

    test('the phone that drifted from the clock moves back to it', () async {
      final app = await _start();
      app.says('a');
      await app.settle();
      app.engine.emitPosition(Duration.zero);
      await app.settle();

      // 5 seconds went by on the clock, and the sound is still at the start (it waited to fetch more data).
      app.time.pass(const Duration(seconds: 5));
      app.sync.watchOver();
      await app.settle();

      expect(app.engine.seeks.last, const Duration(seconds: 5));
    });

    test('the phone moves back at most once in 4 seconds', () async {
      final app = await _start();
      app.says('a');
      await app.settle();
      app.engine.emitPosition(Duration.zero);
      app.time.pass(const Duration(seconds: 5));
      app.sync.watchOver();
      await app.settle();
      final seeks = app.engine.seeks.length;

      app.time.pass(const Duration(seconds: 1));
      app.sync.watchOver();
      await app.settle();
      expect(app.engine.seeks.length, seeks);

      app.time.pass(const Duration(seconds: 4));
      app.sync.watchOver();
      await app.settle();
      expect(app.engine.seeks.length, seeks + 1);
    });

    test('a small difference (under 0.7 seconds) is left alone', () async {
      final app = await _start();
      app.says('a');
      await app.settle();
      app.time.pass(const Duration(milliseconds: 600));
      app.engine.emitPosition(Duration.zero);
      await app.settle();
      final seeks = app.engine.seeks.length;

      app.sync.watchOver();
      await app.settle();

      expect(app.engine.seeks.length, seeks);
    });
  });

  group('when the message of the next song does not come', () {
    test('the phone does not ask before a moment has gone by after the end of the song', () async {
      final app = await _start();
      app.says('a');
      await app.settle();
      final asked = app.backend.playbackCalls;

      // The song ended 0.5 seconds ago: the message is on its way.
      app.time.pass(const Duration(milliseconds: 30500));
      app.sync.watchOver();
      await app.settle();

      expect(app.backend.playbackCalls, asked);
    });

    test(
      'a moment later it asks the backend, and plays what the backend says',
      () async {
        final app = await _start();
        app.says('a');
        await app.settle();
        final asked = app.backend.playbackCalls;

        // The next song started when the first ended, 31.6 seconds ago... and the socket said nothing.
        app.time.pass(const Duration(milliseconds: 31600));
        app.backend.playbacks[_eventId] = playbackRow(
          track: _song('b'),
          serverTime: app.time.ms,
          startedAt: app.time.ms - 1600,
        );
        app.sync.watchOver();
        await app.settle();

        expect(app.backend.playbackCalls, asked + 1);
        expect(app.engine.loads.last, 'https://p.test/b.mp3');
        expect(app.engine.seeks.last, const Duration(milliseconds: 1600));
      },
    );

    test('it does not ask again and again: once in 3 seconds', () async {
      final app = await _start();
      app.says('a');
      await app.settle();
      app.time.pass(const Duration(seconds: 33));
      app.sync.watchOver();
      await app.settle();
      final asked = app.backend.playbackCalls;

      app.time.pass(const Duration(seconds: 1));
      app.sync.watchOver();
      await app.settle();

      expect(app.backend.playbackCalls, asked);
    });

    test('a room that did not start asks when its start has come and no message did', () async {
      final app = await _start();
      app.controller.apply(
        RoomPlayback(
          status: RoomStatus.upcoming,
          serverTimeMs: app.time.ms,
          nextChangeAtMs: app.time.ms + 60000,
        ),
      );
      await app.settle();
      final asked = app.backend.playbackCalls;

      app.time.pass(const Duration(seconds: 61));
      app.sync.watchOver();
      await app.settle();
      expect(app.backend.playbackCalls, asked);

      app.time.pass(const Duration(seconds: 1));
      app.sync.watchOver();
      await app.settle();
      expect(app.backend.playbackCalls, asked + 1);
    });
  });

  group('when the song cannot be loaded', () {
    test(
      'nothing is told, and the phone tries again 3 seconds later',
      () async {
        final app = await _start();
        app.engine.loadError = Exception('the address is too old');

        app.says('a');
        await app.settle();
        expect(app.player.track, isNull);
        expect(app.player.problem, isNull);
        expect(app.engine.loads, hasLength(1));

        // Too soon: nothing happens.
        app.time.pass(const Duration(seconds: 1));
        app.sync.watchOver();
        await app.settle();
        expect(app.engine.loads, hasLength(1));

        app.engine.loadError = null;
        app.time.pass(const Duration(seconds: 3));
        app.sync.watchOver();
        await app.settle();

        expect(app.engine.loads, hasLength(2));
        expect(app.player.track!.title, 'Song a');
        expect(app.engine.isPlaying, isTrue);
      },
    );
  });

  group('when the clock never spoke', () {
    Future<_Sync> brokenClock() => _start(
      given: FakeAuthBackend()
        ..playbackAnswer = (options) async =>
            jsonAnswer('{"detail":"boom"}', 500),
    );

    test(
      'the first call failed: nothing is known, and the phone says why',
      () async {
        final app = await brokenClock();

        expect(app.clock, isNull);
        expect(app.backend.playbackCalls, 1);
        expect(app.problem, contains('could not tell what plays'));
      },
    );

    test('it asks again after 3 seconds, then 6, 12, 24 and every 30 seconds at most', () async {
      final app = await brokenClock();
      final asked = <int>[];
      var calls = app.backend.playbackCalls;

      for (var second = 1; second <= 120; second++) {
        app.time.pass(const Duration(seconds: 1));
        app.sync.watchOver();
        await app.settle();
        if (app.backend.playbackCalls > calls) {
          asked.add(second);
          calls = app.backend.playbackCalls;
        }
      }

      // 3 s after the start, then 6 s later, 12, 24, 30, 30...
      expect(asked.take(5).toList(), [3, 9, 21, 45, 75]);
      expect(asked.length, 6);
    });

    test(
      'when the backend is well again the phone gets the song and plays it',
      () async {
        final app = await brokenClock();
        app.backend.playbackAnswer = null;
        app.backend.playbacks[_eventId] = playbackRow(
          track: _song('a'),
          serverTime: app.time.ms + 4000,
          startedAt: app.time.ms,
        );

        app.time.pass(const Duration(seconds: 4));
        app.sync.watchOver();
        await app.settle();

        expect(app.clock!.track!.title, 'Song a');
        expect(app.engine.loads, ['https://p.test/a.mp3']);
        expect(app.problem, isNull);
      },
    );

    test('an older backend that does not know the call (404) says that the room cannot play', () async {
      final app = await _start(
        given: FakeAuthBackend()
          ..playbackAnswer = (options) async =>
              jsonAnswer('{"detail":"Not found."}', 404),
      );

      expect(
        app.problem,
        allOf(contains('room clock'), contains('update the backend')),
      );
      expect(app.engine.loads, isEmpty);
    });

    test(
      'a phone with no network is not told anything: the red strip says it',
      () async {
        final app = await _start(
          given: FakeAuthBackend()
            ..playbackAnswer = (options) async =>
                throw DioException.connectionError(
                  requestOptions: options,
                  reason: 'no network',
                ),
        );

        expect(app.problem, isNull);
      },
    );

    test('the sentence of the problem is made for every kind of problem', () {
      expect(
        roomClockProblemSentence(
          DioException(
            requestOptions: RequestOptions(path: 'x'),
            response: Response(
              requestOptions: RequestOptions(path: 'x'),
              statusCode: 404,
            ),
            type: DioExceptionType.badResponse,
          ),
        ),
        contains('older version'),
      );
      expect(roomClockProblemSentence(StateError('?')), isNotNull);
      expect(
        roomClockProblemSentence(
          DioException.connectionTimeout(
            timeout: const Duration(seconds: 5),
            requestOptions: RequestOptions(path: 'x'),
          ),
        ),
        isNull,
      );
    });
  });
}
