import 'dart:async';

import 'package:app/data/login_status.dart';
import 'package:app/data/player_controller.dart';
import 'package:app/data/playlist_queue.dart';
import 'package:app/data/track.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_audio_engine.dart';
import '../helpers/recording_action_log.dart';

// The one player of the app (mini phase 3.3): one preview at a time, play, pause and
// play again, the position, a preview that cannot be played, and the log out.

const _getLucky = Track(
  id: '1',
  title: 'Get Lucky',
  artist: 'Daft Punk',
  previewUrl: 'https://example.com/get-lucky.mp3',
);
const _oneMoreTime = Track(
  id: '2',
  title: 'One More Time',
  artist: 'Daft Punk',
  previewUrl: 'https://example.com/one-more-time.mp3',
);
const _noPreview = Track(id: '3', title: 'Digital Love', artist: 'Daft Punk');

/// The login status of the tests: a test changes it to log out.
class _Status extends Notifier<LoginStatus> {
  @override
  LoginStatus build() => LoginStatus.signedIn;

  void set(LoginStatus status) => state = status;
}

final _statusProvider = NotifierProvider<_Status, LoginStatus>(_Status.new);

/// The songs of each playlist, as the backend says them now (a test changes them, like a message
/// `PLAYLIST_SYNCED` of the socket does in the app).
class _Playlists extends Notifier<Map<String, List<Track>>> {
  @override
  Map<String, List<Track>> build() => const {};

  void set(String playlistId, List<Track> songs) =>
      state = {...state, playlistId: songs};
}

final _playlistsProvider =
    NotifierProvider<_Playlists, Map<String, List<Track>>>(_Playlists.new);

/// The player of a test where the songs of the playlists come from [_playlistsProvider] (no backend).
_App _startWithPlaylists() => _start(
  overrides: [
    playlistQueueProvider.overrideWith(
      (ref, playlistId) => ref.watch(_playlistsProvider)[playlistId],
    ),
  ],
);

const _a = Track(
  id: 'a',
  title: 'A',
  artist: 'X',
  previewUrl: 'https://example.com/a.mp3',
);
const _b = Track(
  id: 'b',
  title: 'B',
  artist: 'X',
  previewUrl: 'https://example.com/b.mp3',
);
const _c = Track(
  id: 'c',
  title: 'C',
  artist: 'X',
  previewUrl: 'https://example.com/c.mp3',
);
const _d = Track(
  id: 'd',
  title: 'D',
  artist: 'X',
  previewUrl: 'https://example.com/d.mp3',
);

class _App {
  _App(this.container, this.engine);

  final ProviderContainer container;
  final FakeAudioEngine engine;

  PlayerState get player => container.read(playerControllerProvider);
  PlayerController get controller =>
      container.read(playerControllerProvider.notifier);

  /// The statuses that the player went through, in order.
  final List<PlayStatus> seen = [];

  /// Lets the events of the engine arrive.
  Future<void> settle() => pumpEventQueue();
}

_App _start({FakeAudioEngine? engine, List<Override> overrides = const []}) {
  final fake = engine ?? FakeAudioEngine();
  final container = ProviderContainer(
    overrides: [
      audioEngineProvider.overrideWithValue(fake),
      loginStatusProvider.overrideWith((ref) => ref.watch(_statusProvider)),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  final app = _App(container, fake);
  container.listen(playerControllerProvider, (previous, next) {
    if (app.seen.isEmpty || app.seen.last != next.status) {
      app.seen.add(next.status);
    }
  }, fireImmediately: true);
  return app;
}

void main() {
  group('the start', () {
    test('no song, nothing plays, the preview is 30 seconds', () {
      final app = _start();

      expect(app.player.track, isNull);
      expect(app.player.status, PlayStatus.idle);
      expect(app.player.position, Duration.zero);
      expect(app.player.duration, const Duration(seconds: 30));
      expect(app.player.problem, isNull);
      expect(app.engine.loads, isEmpty);
    });
  });

  group('a tap on a song that is not loaded', () {
    test(
      'it starts at once as loading, loads the preview, then plays',
      () async {
        final app = _start();

        final started = app.controller.toggle(_getLucky);
        expect(app.player.track, _getLucky);
        expect(app.player.status, PlayStatus.loading);
        await started;
        await app.settle();

        expect(app.engine.loads, ['https://example.com/get-lucky.mp3']);
        expect(app.engine.plays, 1);
        expect(app.engine.isPlaying, isTrue);
        expect(app.player.status, PlayStatus.playing);
        expect(app.player.track, _getLucky);
      },
    );

    test('it goes loading, then playing: never paused in between', () async {
      final app = _start();

      await app.controller.toggle(_getLucky);
      await app.settle();

      expect(app.seen, [
        PlayStatus.idle,
        PlayStatus.loading,
        PlayStatus.playing,
      ]);
    });

    test('while the sound is fetched the status stays loading', () async {
      final app = _start();
      app.engine.loadGate = Completer<void>();

      final started = app.controller.toggle(_getLucky);
      await app.settle();
      expect(app.player.status, PlayStatus.loading);
      expect(app.engine.plays, 0);

      app.engine.loadGate!.complete();
      await started;
      await app.settle();
      expect(app.player.status, PlayStatus.playing);
    });

    test('a song with no preview: a sentence, and nothing is loaded', () async {
      final app = _start();

      await app.controller.toggle(_noPreview);

      expect(app.player.problem, 'This song has no preview.');
      expect(app.player.track, isNull);
      expect(app.player.status, PlayStatus.idle);
      expect(app.engine.loads, isEmpty);
    });

    test('a preview that cannot be loaded (an old address, no network): a '
        'sentence, and nothing plays', () async {
      final app = _start();
      app.engine.loadError = Exception('404');

      await app.controller.toggle(_getLucky);
      await app.settle();

      expect(app.player.problem, 'This preview cannot be played right now.');
      expect(app.player.track, isNull);
      expect(app.player.status, PlayStatus.idle);
      expect(app.engine.plays, 0);
    });

    test('a preview that loads but cannot start: the same sentence, and the '
        'engine is stopped (nothing plays for a forgotten song)', () async {
      final app = _start();
      app.engine.playError = Exception('NotAllowedError: blocked');

      await app.controller.toggle(_getLucky);
      await app.settle();

      expect(app.player.problem, 'This preview cannot be played right now.');
      expect(app.player.status, PlayStatus.idle);
      expect(app.player.track, isNull);
      expect(app.engine.stops, 1);
      expect(app.engine.isPlaying, isFalse);
    });

    test('the web says AbortError for the first play() (the audio element is '
        'put in the page again) and the sound goes on: not a problem', () async {
      final app = _start();
      app.engine.playError = Exception(
        'AbortError: The play() request was interrupted because the media was '
        'removed from the document.',
      );

      await app.controller.toggle(_getLucky);
      await app.settle();

      expect(app.player.problem, isNull);
      expect(app.player.track, _getLucky);
      expect(app.player.status, PlayStatus.playing);
      expect(app.engine.stops, 0);
    });

    test(
      'a play() that fails late for a song that was replaced is dropped: the '
      'new song goes on',
      () async {
        final app = _start();
        final gate = Completer<void>();
        app.engine.playError = Exception('NotAllowedError: blocked');
        app.engine.playGate = gate;
        await app.controller.toggle(_getLucky);
        await app.settle();
        app.engine.playError = null;
        app.engine.playGate = null;

        await app.controller.toggle(_oneMoreTime);
        await app.settle();
        expect(app.player.track, _oneMoreTime);
        expect(app.player.status, PlayStatus.playing);

        gate.complete();
        await app.settle();

        expect(app.player.problem, isNull);
        expect(app.player.track, _oneMoreTime);
        expect(app.player.status, PlayStatus.playing);
        expect(app.engine.isPlaying, isTrue);
      },
    );

    test('the sentence of a problem goes when the next song starts', () async {
      final app = _start();
      app.engine.loadError = Exception('404');
      await app.controller.toggle(_getLucky);
      await app.settle();
      expect(app.player.problem, isNotNull);
      app.engine.loadError = null;

      await app.controller.toggle(_getLucky);
      await app.settle();

      expect(app.player.problem, isNull);
      expect(app.player.status, PlayStatus.playing);
    });
  });

  group('the same song again', () {
    test('a tap while it plays pauses it, in the same place', () async {
      final app = _start();
      await app.controller.toggle(_getLucky);
      await app.settle();
      app.engine.emitPosition(const Duration(seconds: 7));
      await app.settle();

      await app.controller.toggle(_getLucky);
      await app.settle();

      expect(app.engine.pauses, 1);
      expect(app.engine.isPlaying, isFalse);
      expect(app.player.status, PlayStatus.paused);
      expect(app.player.position, const Duration(seconds: 7));
      expect(app.player.track, _getLucky);
    });

    test(
      'a tap while it waits plays it again (it is not loaded again)',
      () async {
        final app = _start();
        await app.controller.toggle(_getLucky);
        await app.settle();
        await app.controller.toggle(_getLucky);
        await app.settle();

        await app.controller.toggle(_getLucky);
        await app.settle();

        expect(app.engine.loads, hasLength(1));
        expect(app.engine.plays, 2);
        expect(app.player.status, PlayStatus.playing);
      },
    );

    test('a tap while it loads cancels it', () async {
      final app = _start();
      app.engine.loadGate = Completer<void>();
      final started = app.controller.toggle(_getLucky);
      await app.settle();

      await app.controller.toggle(_getLucky);
      app.engine.loadGate!.complete();
      await started;
      await app.settle();

      expect(app.player.status, PlayStatus.idle);
      expect(app.player.track, isNull);
      expect(app.engine.stops, 1);
      expect(app.engine.plays, 0);
    });
  });

  group('only one preview at a time', () {
    test('another song replaces the first: loaded, then played', () async {
      final app = _start();
      await app.controller.toggle(_getLucky);
      await app.settle();

      await app.controller.toggle(_oneMoreTime);
      await app.settle();

      expect(app.engine.loads, [
        'https://example.com/get-lucky.mp3',
        'https://example.com/one-more-time.mp3',
      ]);
      expect(app.player.track, _oneMoreTime);
      expect(app.player.status, PlayStatus.playing);
      expect(app.player.position, Duration.zero);
    });

    test('the position of the first song is not kept for the second', () async {
      final app = _start();
      await app.controller.toggle(_getLucky);
      await app.settle();
      app.engine.emitPosition(const Duration(seconds: 20));
      await app.settle();

      await app.controller.toggle(_oneMoreTime);

      expect(app.player.position, Duration.zero);
    });

    test('a first song that was still loading never plays when a second one '
        'was started', () async {
      final app = _start();
      final firstGate = Completer<void>();
      app.engine.loadGate = firstGate;
      final first = app.controller.toggle(_getLucky);
      await app.settle();
      app.engine.loadGate = null;

      await app.controller.toggle(_oneMoreTime);
      await app.settle();
      expect(app.engine.plays, 1);

      firstGate.complete();
      await first;
      await app.settle();

      expect(app.engine.plays, 1);
      expect(app.player.track, _oneMoreTime);
    });

    test('a first song that failed late does not say a problem for the '
        'second', () async {
      final app = _start();
      final firstGate = Completer<void>();
      app.engine.loadGate = firstGate;
      app.engine.loadError = Exception('404');
      final first = app.controller.toggle(_getLucky);
      await app.settle();
      app.engine.loadGate = null;
      app.engine.loadError = null;
      await app.controller.toggle(_oneMoreTime);
      await app.settle();

      firstGate.complete();
      await first;
      await app.settle();

      expect(app.player.problem, isNull);
      expect(app.player.status, PlayStatus.playing);
    });
  });

  group('the end of the preview', () {
    test(
      'it pauses at the start, and a tap plays it again from the start',
      () async {
        final app = _start();
        await app.controller.toggle(_getLucky);
        await app.settle();
        app.engine.emitPosition(const Duration(seconds: 29));
        await app.settle();

        app.engine.finish();
        await app.settle();

        expect(app.player.status, PlayStatus.paused);
        expect(app.player.position, Duration.zero);
        expect(app.player.track, _getLucky);
        expect(app.engine.pauses, 1);

        await app.controller.toggle(_getLucky);
        await app.settle();

        expect(app.engine.seeks, [Duration.zero]);
        expect(app.engine.plays, 2);
        expect(app.player.status, PlayStatus.playing);
      },
    );

    test(
      'an engine that keeps saying "completed" for a moment after the new '
      'play (the web) does not pause the sound again (found in Chrome)',
      () async {
        final app = _start();
        app.engine.staysCompletedUntilReady = true;
        await app.controller.toggle(_getLucky);
        await app.settle();
        app.engine.finish();
        await app.settle();
        expect(app.engine.pauses, 1);

        await app.controller.toggle(_getLucky);
        await app.settle();

        // The old end is heard again, and it is not a new end: no second pause.
        expect(app.engine.pauses, 1);
        expect(app.engine.plays, 2);
        expect(app.engine.isPlaying, isTrue);

        // The platform says that the sound is ready: now it plays.
        app.engine.ready();
        await app.settle();
        expect(app.player.status, PlayStatus.playing);
        app.engine.emitPosition(const Duration(seconds: 3));
        await app.settle();
        expect(app.player.position, const Duration(seconds: 3));

        // A real second end counts again.
        app.engine.finish();
        await app.settle();
        expect(app.player.status, PlayStatus.paused);
        expect(app.player.position, Duration.zero);
        expect(app.engine.pauses, 2);
      },
    );

    test(
      'a song that is started after an end is not "ended": pause then resume '
      'goes on from where it was',
      () async {
        final app = _start();
        await app.controller.toggle(_getLucky);
        await app.settle();
        app.engine.finish();
        await app.settle();

        await app.controller.toggle(_oneMoreTime);
        await app.settle();
        app.engine.emitPosition(const Duration(seconds: 10));
        await app.settle();
        await app.controller.pause();
        await app.settle();
        await app.controller.resume();
        await app.settle();

        expect(app.engine.seeks, isEmpty);
        expect(app.player.position, const Duration(seconds: 10));
        expect(app.player.status, PlayStatus.playing);
      },
    );

    test(
      'a position that comes after the end does not move the player',
      () async {
        final app = _start();
        await app.controller.toggle(_getLucky);
        await app.settle();
        app.engine.finish();
        await app.settle();

        app.engine.emitPosition(const Duration(seconds: 30));
        await app.settle();

        expect(app.player.position, Duration.zero);
      },
    );
  });

  group('the position and the length', () {
    test('the position follows the engine', () async {
      final app = _start();
      await app.controller.toggle(_getLucky);
      await app.settle();

      app.engine.emitPosition(const Duration(seconds: 3));
      await app.settle();
      expect(app.player.position, const Duration(seconds: 3));
      app.engine.emitPosition(const Duration(seconds: 4));
      await app.settle();
      expect(app.player.position, const Duration(seconds: 4));
    });

    test('a position when there is no song is ignored', () async {
      final app = _start();

      app.engine.emitPosition(const Duration(seconds: 3));
      await app.settle();

      expect(app.player.position, Duration.zero);
    });

    test('the length that the engine says replaces the 30 seconds', () async {
      final app = _start();
      app.engine.soundLength = const Duration(seconds: 29, milliseconds: 500);
      await app.controller.toggle(_getLucky);
      await app.settle();

      expect(
        app.player.duration,
        const Duration(seconds: 29, milliseconds: 500),
      );
    });

    test('an unknown or empty length keeps the 30 seconds', () async {
      final app = _start();
      app.engine.soundLength = null;
      await app.controller.toggle(_getLucky);
      await app.settle();
      app.engine.emitDuration(null);
      app.engine.emitDuration(Duration.zero);
      await app.settle();

      expect(app.player.duration, const Duration(seconds: 30));
    });

    test('a length when there is no song is ignored', () async {
      final app = _start();

      app.engine.emitDuration(const Duration(seconds: 12));
      await app.settle();

      expect(app.player.duration, const Duration(seconds: 30));
    });

    test('seek moves inside the preview', () async {
      final app = _start();
      await app.controller.toggle(_getLucky);
      await app.settle();

      await app.controller.seek(const Duration(seconds: 12));

      expect(app.engine.seeks, [const Duration(seconds: 12)]);
    });

    test(
      'seek stays inside: before 0 is 0, after the end is the end',
      () async {
        final app = _start();
        await app.controller.toggle(_getLucky);
        await app.settle();

        await app.controller.seek(const Duration(seconds: -5));
        await app.controller.seek(const Duration(seconds: 99));

        expect(app.engine.seeks, [Duration.zero, const Duration(seconds: 30)]);
      },
    );

    test('seek with no song does nothing', () async {
      final app = _start();

      await app.controller.seek(const Duration(seconds: 5));

      expect(app.engine.seeks, isEmpty);
      expect(app.player.position, Duration.zero);
    });

    test(
      'seek shows the new place at once (the engine tells it later)',
      () async {
        final app = _start();
        await app.controller.toggle(_getLucky);
        await app.settle();

        await app.controller.seek(const Duration(seconds: 12));

        expect(app.player.position, const Duration(seconds: 12));
        // A cut seek shows the cut place.
        await app.controller.seek(const Duration(seconds: 99));
        expect(app.player.position, const Duration(seconds: 30));
        await app.controller.seek(const Duration(seconds: -5));
        expect(app.player.position, Duration.zero);
      },
    );

    test('seek while it waits works too: the song stays paused', () async {
      final app = _start();
      await app.controller.toggle(_getLucky);
      await app.settle();
      await app.controller.pause();
      await app.settle();

      await app.controller.seek(const Duration(seconds: 8));
      await app.settle();

      expect(app.player.status, PlayStatus.paused);
      expect(app.player.position, const Duration(seconds: 8));
      expect(app.engine.plays, 1);
    });

    test('seek after the end is a new start: a tap on play goes on from the '
        'new place, not from 0, and the old end is not heard again', () async {
      final app = _start();
      app.engine.staysCompletedUntilReady = true;
      await app.controller.toggle(_getLucky);
      await app.settle();
      app.engine.finish();
      await app.settle();
      expect(app.player.position, Duration.zero);

      await app.controller.seek(const Duration(seconds: 10));
      await app.settle();
      expect(app.player.position, const Duration(seconds: 10));

      await app.controller.resume();
      await app.settle();

      // No seek to 0: the end was forgotten by the seek.
      expect(app.engine.seeks, [const Duration(seconds: 10)]);
      expect(app.engine.plays, 2);
      // The engine still says "completed" for a moment: it is not a new end.
      expect(app.engine.pauses, 1);
      app.engine.ready();
      await app.settle();
      expect(app.player.status, PlayStatus.playing);
      app.engine.emitPosition(const Duration(seconds: 11));
      await app.settle();
      expect(app.player.position, const Duration(seconds: 11));
    });
  });

  group('waiting for more sound', () {
    test('the sound stops to fetch more: loading, then playing again by '
        'itself', () async {
      final app = _start();
      await app.controller.toggle(_getLucky);
      await app.settle();

      app.engine.buffer();
      await app.settle();
      expect(app.player.status, PlayStatus.loading);

      app.engine.ready();
      await app.settle();
      expect(app.player.status, PlayStatus.playing);
    });

    test(
      'the engine that is only loading (not asked to play) changes nothing',
      () async {
        final app = _start();
        await app.controller.toggle(_getLucky);
        await app.settle();
        await app.controller.toggle(_getLucky);
        await app.settle();
        expect(app.player.status, PlayStatus.paused);

        app.engine.buffer();
        await app.settle();

        expect(app.player.status, PlayStatus.paused);
      },
    );

    test(
      'a message of the engine when there is no song changes nothing',
      () async {
        final app = _start();

        app.engine.ready();
        app.engine.buffer();
        app.engine.finish();
        await app.settle();

        expect(app.player, const PlayerState());
      },
    );
  });

  group('pause, resume and stop', () {
    test('pause and resume with no song do nothing', () async {
      final app = _start();

      await app.controller.pause();
      await app.controller.resume();

      expect(app.engine.pauses, 0);
      expect(app.engine.plays, 0);
    });

    test('pause then resume', () async {
      final app = _start();
      await app.controller.toggle(_getLucky);
      await app.settle();

      await app.controller.pause();
      await app.settle();
      expect(app.player.status, PlayStatus.paused);

      await app.controller.resume();
      await app.settle();
      expect(app.player.status, PlayStatus.playing);
    });

    test('stop forgets the song', () async {
      final app = _start();
      await app.controller.toggle(_getLucky);
      await app.settle();

      await app.controller.stop();
      await app.settle();

      expect(app.player, const PlayerState());
      expect(app.engine.stops, 1);
    });
  });

  group('the log out', () {
    test('a user who logs out stops the preview', () async {
      final app = _start();
      await app.controller.toggle(_getLucky);
      await app.settle();

      app.container.read(_statusProvider.notifier).set(LoginStatus.signedOut);
      await app.settle();

      expect(app.player, const PlayerState());
      expect(app.engine.stops, 1);
    });

    test('another change of the login status keeps the preview', () async {
      final app = _start();
      await app.controller.toggle(_getLucky);
      await app.settle();

      app.container.read(_statusProvider.notifier).set(LoginStatus.checking);
      await app.settle();

      expect(app.player.status, PlayStatus.playing);
    });
  });

  group('the end of the app', () {
    test(
      'a message of the engine after the player was let go does nothing',
      () async {
        final app = _start();
        await app.controller.toggle(_getLucky);
        await app.settle();

        app.container.dispose();
        app.engine.emitPosition(const Duration(seconds: 3));
        app.engine.ready();
        await app.settle();

        expect(app.engine.loads, hasLength(1));
      },
    );
  });

  group('PlayerState', () {
    test('copyWith changes only what it is given', () {
      const state = PlayerState(
        track: _getLucky,
        status: PlayStatus.playing,
        position: Duration(seconds: 3),
        problem: 'x',
      );

      final next = state.copyWith(position: const Duration(seconds: 4));

      expect(next.track, _getLucky);
      expect(next.status, PlayStatus.playing);
      expect(next.position, const Duration(seconds: 4));
      expect(next.duration, const Duration(seconds: 30));
      expect(next.problem, 'x');
    });

    test('equal when everything is equal, and each part counts', () {
      const base = PlayerState(track: _getLucky, status: PlayStatus.paused);
      expect(
        base,
        const PlayerState(track: _getLucky, status: PlayStatus.paused),
      );
      expect(
        base.hashCode,
        const PlayerState(track: _getLucky, status: PlayStatus.paused).hashCode,
      );
      expect(
        base,
        isNot(
          const PlayerState(track: _oneMoreTime, status: PlayStatus.paused),
        ),
      );
      expect(
        base,
        isNot(const PlayerState(track: _getLucky, status: PlayStatus.playing)),
      );
      expect(base, isNot(base.copyWith(position: const Duration(seconds: 1))));
      expect(base, isNot(base.copyWith(duration: const Duration(seconds: 20))));
      expect(
        base,
        isNot(
          const PlayerState(
            track: _getLucky,
            status: PlayStatus.paused,
            problem: 'x',
          ),
        ),
      );
    });

    group('progress (how much of the preview was played, 0 to 1)', () {
      PlayerState at(int seconds, {int length = 30}) => PlayerState(
        track: _getLucky,
        position: Duration(seconds: seconds),
        duration: Duration(seconds: length),
      );

      test('is the position divided by the length', () {
        expect(at(0).progress, 0);
        expect(at(15).progress, 0.5);
        expect(at(6).progress, closeTo(0.2, 0.0001));
        expect(at(30).progress, 1);
        expect(at(10, length: 20).progress, 0.5);
        // Milliseconds count too.
        expect(
          const PlayerState(position: Duration(milliseconds: 7500)).progress,
          0.25,
        );
      });

      test('is never under 0 or over 1', () {
        expect(at(45).progress, 1);
        expect(at(-3).progress, 0);
      });

      test('is 0 when the length is not known (never a division by 0)', () {
        expect(at(5, length: 0).progress, 0);
        expect(at(0, length: 0).progress, 0);
        expect(
          const PlayerState(
            position: Duration(seconds: 5),
            duration: Duration(seconds: -1),
          ).progress,
          0,
        );
      });
    });

    test('toString says the song, the status and the position', () {
      expect(
        const PlayerState(
          track: _getLucky,
          status: PlayStatus.playing,
        ).toString(),
        'PlayerState(Get Lucky, PlayStatus.playing, 0:00:00.000000)',
      );
    });
  });

  group('ensurePlaying (4.19)', () {
    test('starts a song when nothing plays', () async {
      final app = _start();

      await app.controller.ensurePlaying(_getLucky);
      await app.settle();

      expect(app.engine.loads, [_getLucky.previewUrl]);
      expect(app.player.track, _getLucky);
      expect(app.player.status, PlayStatus.playing);
    });

    test(
      'does nothing for a song that plays already (toggle would pause it)',
      () async {
        final app = _start();
        await app.controller.ensurePlaying(_getLucky);
        await app.settle();

        await app.controller.ensurePlaying(_getLucky);
        await app.settle();

        expect(app.engine.loads, hasLength(1));
        expect(app.engine.pauses, 0);
        expect(app.player.status, PlayStatus.playing);
      },
    );

    test('does nothing for a song that is being fetched', () async {
      final app = _start();
      app.engine.loadGate = Completer<void>();
      final first = app.controller.ensurePlaying(_getLucky);
      await app.settle();
      expect(app.player.status, PlayStatus.loading);

      await app.controller.ensurePlaying(_getLucky);

      expect(app.engine.loads, hasLength(1));
      expect(app.player.status, PlayStatus.loading);
      app.engine.loadGate!.complete();
      await first;
      await app.settle();
      expect(app.player.status, PlayStatus.playing);
    });

    test('a song that is paused starts again from the beginning', () async {
      final app = _start();
      await app.controller.ensurePlaying(_getLucky);
      await app.settle();
      await app.controller.pause();
      await app.settle();
      expect(app.player.status, PlayStatus.paused);

      await app.controller.ensurePlaying(_getLucky);
      await app.settle();

      expect(app.engine.loads, hasLength(2));
      expect(app.player.status, PlayStatus.playing);
    });

    test('another song replaces the one that plays', () async {
      final app = _start();
      await app.controller.ensurePlaying(_getLucky);
      await app.settle();

      await app.controller.ensurePlaying(_oneMoreTime);
      await app.settle();

      expect(app.engine.loads, [_getLucky.previewUrl, _oneMoreTime.previewUrl]);
      expect(app.player.track, _oneMoreTime);
    });

    test('a preview that cannot be loaded goes back to nothing and says no problem (the user did not ask)', () async {
      final app = _start();
      app.engine.loadError = 'no network';

      await app.controller.ensurePlaying(_getLucky);
      await app.settle();

      expect(app.player.problem, isNull);
      expect(app.player.track, isNull);
      expect(app.player.status, PlayStatus.idle);
    });

    test(
      'a browser that refuses the sound (play fails) is quiet too',
      () async {
        final app = _start();
        app.engine.playError = 'NotAllowedError: play() failed';

        await app.controller.ensurePlaying(_getLucky);
        await app.settle();

        expect(app.player.problem, isNull);
        expect(app.player.track, isNull);
        expect(app.engine.stops, greaterThan(0));
      },
    );

    test('a tap (toggle) on the same song still tells the problem', () async {
      final app = _start();
      app.engine.loadError = 'no network';
      await app.controller.ensurePlaying(_getLucky);
      await app.settle();

      await app.controller.toggle(_getLucky);
      await app.settle();

      expect(app.player.problem, 'This preview cannot be played right now.');
    });

    test('after a quiet start a tap that fails is not quiet: each start has its own rule', () async {
      final app = _start();
      await app.controller.ensurePlaying(_getLucky);
      await app.settle();
      app.engine.loadError = 'no network';

      await app.controller.toggle(_oneMoreTime);
      await app.settle();

      expect(app.player.problem, 'This preview cannot be played right now.');
    });

    test('a song with no preview gives the problem, like toggle', () async {
      final app = _start();

      await app.controller.ensurePlaying(_noPreview);

      expect(app.player.problem, 'This song has no preview.');
      expect(app.engine.loads, isEmpty);
    });

    group('a room has no queue in the player (the votes decide)', () {
      test(
        'a queue left by a playlist is emptied: no previous, no next',
        () async {
          final app = _start();
          await app.controller.playQueue([_getLucky, _oneMoreTime]);
          await app.settle();
          expect(app.player.queue, hasLength(2));
          expect(app.player.hasNext, isTrue);

          // The room starts its top song.
          await app.controller.ensurePlaying(_oneMoreTime);
          await app.settle();

          expect(app.player.track, _oneMoreTime);
          expect(app.player.queue, isEmpty);
          expect(app.player.queueIndex, 0);
          expect(app.player.hasNext, isFalse);
          expect(app.player.hasPrevious, isFalse);
          expect(app.player.nextTrack, isNull);
        },
      );

      test('also when the song of the room plays already (the same song of '
          'the playlist): the queue still goes', () async {
        final app = _start();
        await app.controller.playQueue([_getLucky, _oneMoreTime]);
        await app.settle();

        await app.controller.ensurePlaying(_getLucky);
        await app.settle();

        expect(app.player.track, _getLucky);
        expect(app.player.status, PlayStatus.playing);
        expect(app.player.queue, isEmpty);
        expect(app.engine.loads, [_getLucky.previewUrl], reason: 'not again');
      });

      test('the end of a song of the room does not start the next song of '
          'the old playlist (the room chooses it)', () async {
        final app = _start();
        await app.controller.playQueue([_getLucky, _oneMoreTime]);
        await app.settle();
        await app.controller.ensurePlaying(_getLucky);
        await app.settle();

        app.engine.finish();
        await app.settle();

        expect(app.player.track, _getLucky);
        expect(app.engine.loads, [_getLucky.previewUrl]);
      });
    });
  });

  group('a live room drives the player (2026-11-18)', () {
    test('playSynced loads the song, starts it at the place of the clock, and the player is synced', () async {
      final app = _start();

      final ok = await app.controller.playSynced(
        _getLucky,
        from: () => const Duration(seconds: 7),
      );
      await app.settle();

      expect(ok, isTrue);
      expect(app.engine.loads, ['https://example.com/get-lucky.mp3']);
      expect(app.engine.seeks, [const Duration(seconds: 7)]);
      expect(app.engine.isPlaying, isTrue);
      expect(app.player.synced, isTrue);
      expect(app.player.status, PlayStatus.playing);
      expect(app.player.problem, isNull);
    });

    test('a song that starts now has no seek', () async {
      final app = _start();

      await app.controller.playSynced(_getLucky, from: () => Duration.zero);

      expect(app.engine.seeks, isEmpty);
      expect(app.engine.plays, 1);
    });

    test('the place is read after the loading: a slow network does not make the phone late', () async {
      final app = _start();
      app.engine.loadGate = Completer<void>();
      var place = const Duration(seconds: 2);

      final started = app.controller.playSynced(_getLucky, from: () => place);
      await app.settle();
      // The loading takes 3 seconds: the clock is at 5 when the sound is there.
      place = const Duration(seconds: 5);
      app.engine.loadGate!.complete();
      await started;

      expect(app.engine.seeks, [const Duration(seconds: 5)]);
    });

    test('the same song again while it plays changes nothing', () async {
      final app = _start();
      await app.controller.playSynced(_getLucky, from: () => Duration.zero);
      await app.settle();

      final again = await app.controller.playSynced(
        _getLucky,
        from: () => const Duration(seconds: 9),
      );

      expect(again, isTrue);
      expect(app.engine.loads, hasLength(1));
      expect(app.engine.seeks, isEmpty);
    });

    test('another song replaces it', () async {
      final app = _start();
      await app.controller.playSynced(_getLucky, from: () => Duration.zero);
      await app.settle();

      await app.controller.playSynced(
        _oneMoreTime,
        from: () => const Duration(seconds: 4),
      );
      await app.settle();

      expect(app.player.track, _oneMoreTime);
      expect(app.player.synced, isTrue);
      expect(app.engine.seeks, [const Duration(seconds: 4)]);
    });

    test('a queue that a playlist left is emptied: the room decides what comes next', () async {
      final app = _start();
      await app.controller.playQueue([_getLucky, _oneMoreTime]);
      await app.settle();
      expect(app.player.queue, hasLength(2));

      await app.controller.playSynced(_oneMoreTime, from: () => Duration.zero);

      expect(app.player.queue, isEmpty);
    });

    test('the user cannot pause, play again, move, skip, stop or start another song', () async {
      final app = _start();
      await app.controller.playSynced(_getLucky, from: () => Duration.zero);
      await app.settle();

      await app.controller.pause();
      await app.controller.resume();
      await app.controller.seek(const Duration(seconds: 3));
      await app.controller.next();
      await app.controller.previous();
      await app.controller.stop();
      await app.controller.toggle(_oneMoreTime);
      await app.controller.toggle(_getLucky);
      await app.controller.playTrack(_oneMoreTime);
      await app.controller.playQueue([_oneMoreTime]);
      await app.settle();

      expect(app.engine.pauses, 0);
      expect(app.engine.stops, 0);
      expect(app.engine.seeks, isEmpty);
      expect(app.engine.loads, ['https://example.com/get-lucky.mp3']);
      expect(app.player.track, _getLucky);
      expect(app.player.status, PlayStatus.playing);
      expect(app.player.synced, isTrue);
    });

    test('releaseRoom stops the sound and frees the player: the buttons work again', () async {
      final app = _start();
      await app.controller.playSynced(_getLucky, from: () => Duration.zero);
      await app.settle();

      await app.controller.releaseRoom();

      expect(app.engine.stops, 1);
      expect(app.player.track, isNull);
      expect(app.player.synced, isFalse);
      await app.controller.toggle(_oneMoreTime);
      await app.settle();
      expect(app.player.track, _oneMoreTime);
      expect(app.player.synced, isFalse);
    });

    test('releaseRoom does nothing when no room drives the player', () async {
      final app = _start();
      await app.controller.toggle(_getLucky);
      await app.settle();

      await app.controller.releaseRoom();

      expect(app.engine.stops, 0);
      expect(app.player.track, _getLucky);
      expect(app.player.status, PlayStatus.playing);
    });

    test(
      'resumeSynced plays the sound again when something else paused it',
      () async {
        final app = _start();
        await app.controller.playSynced(_getLucky, from: () => Duration.zero);
        await app.settle();
        await app.engine.pause();
        await app.settle();
        expect(app.player.status, PlayStatus.paused);

        await app.controller.resumeSynced();
        await app.settle();

        expect(app.engine.plays, 2);
        expect(app.player.status, PlayStatus.playing);
      },
    );

    test('resumeSynced does nothing for a sound that plays, that reached its end, or when no room drives the player', () async {
      final app = _start();
      await app.controller.resumeSynced();
      await app.controller.toggle(_getLucky);
      await app.settle();
      await app.controller.pause();
      await app.settle();
      await app.controller.resumeSynced();
      expect(app.engine.plays, 1, reason: 'a song that is not of a room');
      await app.controller.stop();

      await app.controller.playSynced(_oneMoreTime, from: () => Duration.zero);
      await app.settle();
      await app.controller.resumeSynced();
      expect(app.engine.plays, 2, reason: 'it plays: nothing to resume');
      app.engine.finish();
      await app.settle();
      await app.controller.resumeSynced();
      expect(app.engine.plays, 2, reason: 'it reached its end');
    });

    test('syncSeek moves the sound of the room, inside the song', () async {
      final app = _start();
      await app.controller.playSynced(_getLucky, from: () => Duration.zero);
      await app.settle();

      await app.controller.syncSeek(const Duration(seconds: 11));
      await app.controller.syncSeek(const Duration(seconds: 90));
      await app.controller.syncSeek(const Duration(seconds: -4));

      expect(app.engine.seeks, [
        const Duration(seconds: 11),
        const Duration(seconds: 30),
        Duration.zero,
      ]);
    });

    test('syncSeek does nothing when no room drives the player', () async {
      final app = _start();
      await app.controller.toggle(_getLucky);
      await app.settle();

      await app.controller.syncSeek(const Duration(seconds: 11));

      expect(app.engine.seeks, isEmpty);
    });

    test('a song that cannot be loaded gives no problem, and the player stays in the room with nothing loaded', () async {
      final app = _start();
      app.engine.loadError = Exception('the address is too old');

      final ok = await app.controller.playSynced(
        _getLucky,
        from: () => Duration.zero,
      );

      expect(ok, isFalse);
      expect(app.player.track, isNull);
      expect(app.player.problem, isNull);
      expect(app.player.synced, isTrue);
    });

    test(
      'a song with no preview gives no sound, and the player stays in the room',
      () async {
        final app = _start();

        final ok = await app.controller.playSynced(
          _noPreview,
          from: () => Duration.zero,
        );

        expect(ok, isFalse);
        expect(app.engine.loads, isEmpty);
        expect(app.player.synced, isTrue);
      },
    );

    test('the log out stops even the sound of a room', () async {
      final app = _start();
      await app.controller.playSynced(_getLucky, from: () => Duration.zero);
      await app.settle();

      app.container.read(_statusProvider.notifier).set(LoginStatus.signedOut);
      await app.settle();

      expect(app.engine.stops, 1);
      expect(app.player.track, isNull);
      expect(app.player.synced, isFalse);
    });

    test('the state tells that it is synced, and that is part of what makes two states equal', () {
      const free = PlayerState();
      const room = PlayerState(synced: true);

      expect(free.synced, isFalse);
      expect(room.synced, isTrue);
      expect(room, isNot(free));
      expect(room.hashCode, isNot(free.hashCode));
      expect(room, const PlayerState(synced: true));
      expect(free.copyWith(synced: true), room);
      expect(room.copyWith(status: PlayStatus.loading).synced, isTrue);
    });
  });

  group('the queue follows its playlist (the playlist can be played while it is modified)', () {
    /// Plays [songs] of the playlist `p` from [index], as the editor does.
    Future<_App> playing(List<Track> songs, {int index = 0}) async {
      final app = _startWithPlaylists();
      app.container.read(_playlistsProvider.notifier).set('p', songs);
      await app.controller.playQueue(songs, startIndex: index, playlistId: 'p');
      app.engine.ready();
      await app.settle();
      return app;
    }

    void change(_App app, List<Track> songs, {String playlistId = 'p'}) =>
        app.container.read(_playlistsProvider.notifier).set(playlistId, songs);

    test('the queue knows its playlist', () async {
      final app = await playing([_a, _b, _c]);

      expect(app.player.queuePlaylistId, 'p');
      expect(app.player.track, _a);
      expect(app.player.status, PlayStatus.playing);
    });

    test('somebody moves a song: the next song is the one after the song that plays, now', () async {
      final app = await playing([_a, _b, _c]);

      change(app, [_a, _c, _b]);
      await app.settle();

      expect(app.player.queue, [_a, _c, _b]);
      expect(app.player.queueIndex, 0);
      expect(app.player.nextTrack, _c);
      // What plays is not cut.
      expect(app.player.track, _a);
      expect(app.player.status, PlayStatus.playing);
      expect(app.engine.loads, ['https://example.com/a.mp3']);
    });

    test('the song that plays is moved: it plays on, and the next one is the one after its new place', () async {
      final app = await playing([_a, _b, _c], index: 1);

      change(app, [_b, _a, _c]);
      await app.settle();

      expect(app.player.track, _b);
      expect(app.player.queueIndex, 0);
      expect(app.player.nextTrack, _a);
      expect(app.player.hasPrevious, isFalse);
    });

    test('the song that plays is removed: it plays to its end, then the song that took its place', () async {
      final app = await playing([_a, _b, _c], index: 1);

      change(app, [_a, _c]);
      await app.settle();

      expect(app.player.track, _b);
      expect(app.player.status, PlayStatus.playing);
      expect(app.player.queue, [_a, _c]);
      expect(app.player.nextTrack, _c);

      app.engine.finish();
      await app.settle();

      expect(app.player.track, _c);
      expect(app.player.queueIndex, 1);
      expect(app.engine.loads.last, 'https://example.com/c.mp3');
    });

    test(
      'the first song is removed while it plays: the new first song comes next',
      () async {
        final app = await playing([_a, _b, _c]);

        change(app, [_b, _c]);
        await app.settle();

        expect(app.player.track, _a);
        expect(app.player.queueIndex, -1);
        expect(app.player.nextTrack, _b);
        expect(app.player.hasPrevious, isFalse);

        await app.controller.next();
        await app.settle();

        expect(app.player.track, _b);
        expect(app.player.queueIndex, 0);
      },
    );

    test('a song that is added comes in its place in the queue', () async {
      final app = await playing([_a, _b]);

      change(app, [_a, _d, _b]);
      await app.settle();

      expect(app.player.queue, [_a, _d, _b]);
      expect(app.player.nextTrack, _d);
    });

    test(
      'the last song is removed: nothing comes after the song that plays',
      () async {
        final app = await playing([_a, _b, _c], index: 2);

        change(app, [_a, _b]);
        await app.settle();

        expect(app.player.track, _c);
        expect(app.player.queueIndex, 1);
        expect(app.player.hasNext, isFalse);
      },
    );

    test(
      'a song that is twice in the playlist: the nearest one keeps the place',
      () async {
        final app = await playing([_a, _b, _a], index: 2);

        change(app, [_a, _a, _b]);
        await app.settle();

        expect(app.player.queueIndex, 1);
        expect(app.player.nextTrack, _b);
      },
    );

    test('every song is removed: the song that plays goes on, alone', () async {
      final app = await playing([_a, _b]);

      change(app, const []);
      await app.settle();

      expect(app.player.track, _a);
      expect(app.player.queue, isEmpty);
      expect(app.player.hasNext, isFalse);
      expect(app.player.hasPrevious, isFalse);
    });

    test('the same list again changes nothing', () async {
      final app = await playing([_a, _b, _c]);
      final before = app.player;

      change(app, [_a, _b, _c]);
      await app.settle();

      expect(identical(app.player, before), isTrue);
    });

    test('another playlist changes nothing', () async {
      final app = await playing([_a, _b, _c]);

      change(app, [_c, _b, _a], playlistId: 'q');
      await app.settle();

      expect(app.player.queue, [_a, _b, _c]);
    });

    test('a queue with no playlist does not follow one', () async {
      final app = _startWithPlaylists();
      change(app, [_a, _b]);
      await app.controller.playQueue([_a, _b]);
      await app.settle();

      change(app, [_b, _a]);
      await app.settle();

      expect(app.player.queuePlaylistId, isNull);
      expect(app.player.queue, [_a, _b]);
      expect(app.container.exists(playlistQueueProvider('p')), isFalse);
    });

    test('the playlist is followed only while its queue plays', () async {
      final app = await playing([_a, _b, _c]);
      expect(app.container.exists(playlistQueueProvider('p')), isTrue);

      // A friend sends a song to this device (the remote control): the queue goes, and the follow too.
      await app.controller.ensurePlaying(_d);
      await app.settle();

      expect(app.player.queuePlaylistId, isNull);
      expect(app.container.exists(playlistQueueProvider('p')), isFalse);
      change(app, [_c, _b, _a]);
      await app.settle();
      expect(app.player.queue, isEmpty);
    });

    test('a live room takes the player: the follow stops', () async {
      final app = await playing([_a, _b, _c]);

      await app.controller.playSynced(_d, from: () => Duration.zero);
      await app.settle();
      change(app, [_c, _b, _a]);
      await app.settle();

      expect(app.player.queuePlaylistId, isNull);
      expect(app.player.queue, isEmpty);
      expect(app.container.exists(playlistQueueProvider('p')), isFalse);
    });

    test('the log out stops the follow', () async {
      final app = await playing([_a, _b, _c]);

      app.container.read(_statusProvider.notifier).set(LoginStatus.signedOut);
      await app.settle();

      expect(app.player.queuePlaylistId, isNull);
      expect(app.container.exists(playlistQueueProvider('p')), isFalse);
    });

    test('playing another playlist follows that one', () async {
      final app = await playing([_a, _b, _c]);
      change(app, [_c, _d], playlistId: 'q');

      await app.controller.playQueue([_c, _d], playlistId: 'q');
      await app.settle();
      change(app, [_d, _c], playlistId: 'q');
      change(app, [_b, _a]);
      await app.settle();

      expect(app.player.queuePlaylistId, 'q');
      expect(app.player.queue, [_d, _c]);
      expect(app.container.exists(playlistQueueProvider('p')), isFalse);
    });

    test('playTrack with a playlist follows it too', () async {
      final app = _startWithPlaylists();
      change(app, [_a, _b, _c]);
      await app.controller.playTrack(
        _b,
        queue: [_a, _b, _c],
        index: 1,
        playlistId: 'p',
      );
      await app.settle();

      change(app, [_b, _c, _a]);
      await app.settle();

      expect(app.player.queuePlaylistId, 'p');
      expect(app.player.queueIndex, 0);
      expect(app.player.nextTrack, _c);
    });

    test('the playlist is part of what makes two states equal', () {
      const free = PlayerState(queue: [_a]);
      const followed = PlayerState(queue: [_a], queuePlaylistId: 'p');

      expect(followed, isNot(free));
      expect(free.copyWith(queuePlaylistId: 'p'), followed);
      expect(followed.copyWith(queuePlaylistId: null), free);
      expect(followed.copyWith(queueIndex: 0).queuePlaylistId, 'p');
    });
  });

  group(
    'what the user does with the player is written in the log of the backend',
    () {
      (_App, RecordingActionLog) start({FakeAudioEngine? engine}) {
        final log = RecordingActionLog();
        return (_start(engine: engine, overrides: [log.asOverride]), log);
      }

      test('a song that the user starts', () async {
        final (app, log) = start();

        await app.controller.toggle(_getLucky);
        await app.settle();

        expect(log.actions, [
          (action: 'player.play', detail: 'Get Lucky - Daft Punk'),
        ]);
      });

      test('a pause, and the song again', () async {
        final (app, log) = start();
        await app.controller.toggle(_getLucky);
        app.engine.ready();
        await app.settle();

        await app.controller.toggle(_getLucky);
        await app.settle();
        await app.controller.toggle(_getLucky);
        await app.settle();

        expect(log.names, ['player.play', 'player.pause', 'player.resume']);
        expect(log.actions.last.detail, 'Get Lucky - Daft Punk');
      });

      test(
        'a move inside the song, the next song and the song before',
        () async {
          final (app, log) = start();
          await app.controller.playQueue([_getLucky, _oneMoreTime]);
          app.engine.ready();
          await app.settle();

          await app.controller.seek(const Duration(seconds: 12));
          await app.controller.next();
          await app.settle();
          await app.controller.previous();
          await app.settle();

          expect(log.names, [
            'player.play',
            'player.seek',
            'player.next',
            'player.previous',
          ]);
          expect(log.actions[1].detail, 'Get Lucky - Daft Punk at 0:12');
          expect(log.actions[2].detail, 'One More Time - Daft Punk');
          expect(log.actions[3].detail, 'Get Lucky - Daft Punk');
        },
      );

      test('the end of a song goes on to the next one, with no log', () async {
        final (app, log) = start();
        await app.controller.playQueue([_getLucky, _oneMoreTime]);
        app.engine.ready();
        await app.settle();

        app.engine.finish();
        await app.settle();

        expect(app.player.track, _oneMoreTime);
        expect(log.names, ['player.play']);
      });

      test('a song stopped while it loads', () async {
        final engine = FakeAudioEngine()..loadGate = Completer<void>();
        final (app, log) = start(engine: engine);
        unawaited(app.controller.toggle(_getLucky));
        await app.settle();

        await app.controller.toggle(_getLucky);
        await app.settle();

        expect(log.names, ['player.play', 'player.stop']);
      });

      test('a command of a friend (the remote control) is not logged: the call of the friend is', () async {
        final (app, log) = start();
        await app.controller.toggle(_getLucky);
        app.engine.ready();
        await app.settle();
        log.actions.clear();

        await app.controller.pause(remote: true);
        await app.settle();
        await app.controller.resume(remote: true);
        await app.settle();
        await app.controller.ensurePlaying(_oneMoreTime);
        await app.settle();

        expect(app.engine.pauses, 1);
        expect(app.player.track, _oneMoreTime);
        expect(log.actions, isEmpty);
      });

      test('the clock of a live room is not logged', () async {
        final (app, log) = start();

        await app.controller.playSynced(_getLucky, from: () => Duration.zero);
        app.engine.ready();
        await app.settle();
        await app.controller.syncSeek(const Duration(seconds: 5));
        await app.controller.releaseRoom();
        await app.settle();

        expect(log.actions, isEmpty);
      });

      test('the log out stops the player with no log of the player', () async {
        final (app, log) = start();
        await app.controller.toggle(_getLucky);
        await app.settle();

        app.container.read(_statusProvider.notifier).set(LoginStatus.signedOut);
        await app.settle();

        expect(app.player.track, isNull);
        expect(log.names, ['player.play']);
      });
    },
  );
}
