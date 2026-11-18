import 'dart:async';

import 'package:app/core/audio/audio_engine.dart';

class FakeAudioEngine implements AudioEngine {
  final _state = StreamController<EngineState>.broadcast();
  final _position = StreamController<Duration>.broadcast();
  final _duration = StreamController<Duration?>.broadcast();

  final List<String> loads = [];

  int plays = 0;
  int pauses = 0;
  int stops = 0;

  final List<Duration> seeks = [];

  Object? loadError;

  Object? playError;

  Completer<void>? loadGate;

  Completer<void>? playGate;

  Duration? soundLength = const Duration(seconds: 30);

  bool staysCompletedUntilReady = false;
  bool _finished = false;

  bool _playing = false;
  bool disposed = false;
  Completer<void>? _playEnd;

  bool get isPlaying => _playing;

  void _emit(EngineProcessing processing) {
    if (_state.isClosed) return;
    _state.add(EngineState(playing: _playing, processing: processing));
  }

  void emitPosition(Duration at) => _position.add(at);

  void emitDuration(Duration? length) => _duration.add(length);

  void buffer() => _emit(EngineProcessing.loading);

  void ready() {
    _finished = false;
    _emit(EngineProcessing.ready);
  }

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
    final error = playError;
    final gate = playGate;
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
