import 'dart:async';

import 'package:just_audio/just_audio.dart';

/// What the engine is doing with the sound that it was given.
enum EngineProcessing {
  /// Nothing is loaded (or it was stopped).
  idle,

  /// The sound is being fetched (or the sound stopped to fetch more).
  loading,

  /// The sound is ready: it plays or it waits, depending on [EngineState.playing].
  ready,

  /// The sound reached its end.
  completed,
}

/// The state of the engine: is it fetching, ready or at the end, and does it play?
class EngineState {
  const EngineState({required this.playing, required this.processing});

  /// `true` when the sound is asked to play (even while it is fetched).
  final bool playing;

  final EngineProcessing processing;

  @override
  bool operator ==(Object other) {
    return other is EngineState &&
        other.playing == playing &&
        other.processing == processing;
  }

  @override
  int get hashCode => Object.hash(playing, processing);

  @override
  String toString() => 'EngineState(playing: $playing, $processing)';
}

/// The small part of an audio player that the app needs: load a sound from an
/// address, play, pause, move inside the sound, and tell what happens.
///
/// The app talks to this class and not to `just_audio` directly, so a test can put a
/// fake engine (no sound, no network) in its place (`audioEngineProvider`).
abstract class AudioEngine {
  /// The state of the engine, each time that it changes.
  Stream<EngineState> get state;

  /// Where the sound is now. It changes often while the sound plays.
  Stream<Duration> get position;

  /// The length of the loaded sound, when it is known.
  Stream<Duration?> get duration;

  /// Loads the sound at [url] (and forgets the one before). It waits until the
  /// sound can start, and throws when it cannot (a wrong or old address, no
  /// network).
  Future<void> load(String url);

  /// Starts or resumes the sound. The returned future ends when the sound stops
  /// (it ended, or it was paused): do not wait for it to know that it started.
  Future<void> play();

  Future<void> pause();

  /// Moves to [to] inside the sound.
  Future<void> seek(Duration to);

  /// Stops the sound and forgets it.
  Future<void> stop();

  /// Lets go of the audio of the phone. The engine cannot be used after it.
  Future<void> dispose();
}

/// What the state of `just_audio` means for the app: fetching more sound (*buffering*)
/// is the same as fetching the first (*loading*).
EngineState engineStateOf(PlayerState state) {
  return EngineState(
    playing: state.playing,
    processing: switch (state.processingState) {
      ProcessingState.idle => EngineProcessing.idle,
      ProcessingState.loading ||
      ProcessingState.buffering => EngineProcessing.loading,
      ProcessingState.ready => EngineProcessing.ready,
      ProcessingState.completed => EngineProcessing.completed,
    },
  );
}

/// The real engine: `just_audio` (on Android, iOS and the web).
class JustAudioEngine implements AudioEngine {
  final AudioPlayer _player = AudioPlayer();

  @override
  Stream<EngineState> get state => _player.playerStateStream.map(engineStateOf);

  @override
  Stream<Duration> get position => _player.positionStream;

  @override
  Stream<Duration?> get duration => _player.durationStream;

  @override
  Future<void> load(String url) async {
    // `stop()` first: on the web `just_audio` keeps the players of the sources in a
    // cache with the id of the playlist, which does not change, so a second `setUrl`
    // on the same player played the FIRST song again (found in a real Chrome in 3.3:
    // the page said *Get Lucky* and the browser played *Instant Crush*). `stop()`
    // lets the platform player go, and the next `setUrl` makes a new one.
    await _player.stop();
    await _player.setUrl(url);
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration to) => _player.seek(to);

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> dispose() => _player.dispose();
}
