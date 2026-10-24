import 'dart:async';

import 'package:app/core/audio/audio_engine.dart';

/// A fake audio engine for the tests: no sound, no network. It remembers what it was
/// asked, and a test makes it say what a real engine says (`emitPosition`, `finish`).
///
/// It acts like `just_audio`: `load` goes through *loading* to *ready* (not playing),
/// `play` makes it play, `pause` and `stop` stop it, and `play()` gives a future that
/// ends when the sound stops.
class FakeAudioEngine implements AudioEngine {
  final _state = StreamController<EngineState>.broadcast();
  final _position = StreamController<Duration>.broadcast();
  final _duration = StreamController<Duration?>.broadcast();

  /// The addresses that were loaded, in order.
  final List<String> loads = [];

  /// How many times `play`, `pause` and `stop` were called.
  int plays = 0;
  int pauses = 0;
  int stops = 0;

  /// The places that `seek` was asked to go to, in order.
  final List<Duration> seeks = [];

  /// What `load` throws (for example a wrong address), or `null` for no problem.
  Object? loadError;

  /// What `play` throws, or `null`.
  Object? playError;

  /// A test that holds the loading: `load` waits for it.
  Completer<void>? loadGate;

  /// A test that holds a failing `play`: it throws [playError] only after this.
  Completer<void>? playGate;

  /// How long the sound is, once it is loaded (`null`: not known).
  Duration? soundLength = const Duration(seconds: 30);

  /// Like the web engine: after the end it keeps saying *completed*, even after a
  /// seek and a play, until the test calls [ready] (the late word of the platform).
  bool staysCompletedUntilReady = false;
  bool _finished = false;

  bool _playing = false;
  bool disposed = false;
  Completer<void>? _playEnd;

  /// Does the engine play now?
  bool get isPlaying => _playing;

  void _emit(EngineProcessing processing) {
    if (_state.isClosed) return;
    _state.add(EngineState(playing: _playing, processing: processing));
  }

  /// Says that the sound is at [at] (a real engine says it all the time).
  void emitPosition(Duration at) => _position.add(at);

  /// Says that the sound is [length] long.
  void emitDuration(Duration? length) => _duration.add(length);

  /// Says that the sound fetches more data (it waits, and goes on after).
  void buffer() => _emit(EngineProcessing.loading);

  /// Says that the sound is ready again after [buffer].
  void ready() {
    _finished = false;
    _emit(EngineProcessing.ready);
  }

  /// The sound reaches its end (a real engine keeps *playing* true until a pause).
  void finish() {
    _finished = true;
    _emit(EngineProcessing.completed);
  }

  @override
  Stream<EngineState> get state => _state.stream;

  @override
  Stream<Duration> get position => _position.stream;

  @override
  Stream<Duration?> get duration => _duration.stream;

  @override
  Future<void> load(String url) async {
    loads.add(url);
    // This call fails (or not) as it was when it started, even if it waits.
    final error = loadError;
    _playing = false;
    _emit(EngineProcessing.loading);
    if (loadGate != null) await loadGate!.future;
    if (error != null) {
      _emit(EngineProcessing.idle);
      throw error;
    }
    _emit(EngineProcessing.ready);
    emitDuration(soundLength);
  }

  @override
  Future<void> play() async {
    plays++;
    // This call fails (or not) as it was when it started, even if it waits.
    final error = playError;
    final gate = playGate;
    // The engine says that it plays, and then the call may fail (the web does that).
    _playing = true;
    _emit(
      staysCompletedUntilReady && _finished
          ? EngineProcessing.completed
          : EngineProcessing.ready,
    );
    if (gate != null) await gate.future;
    if (error != null) throw error;
    _playEnd = Completer<void>();
    await _playEnd!.future;
  }

  @override
  Future<void> pause() async {
    pauses++;
    _playing = false;
    _emit(EngineProcessing.ready);
    if (_playEnd != null && !_playEnd!.isCompleted) _playEnd!.complete();
  }

  @override
  Future<void> seek(Duration to) async {
    seeks.add(to);
  }

  @override
  Future<void> stop() async {
    stops++;
    _playing = false;
    _emit(EngineProcessing.idle);
    if (_playEnd != null && !_playEnd!.isCompleted) _playEnd!.complete();
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    await _state.close();
    await _position.close();
    await _duration.close();
  }
}
