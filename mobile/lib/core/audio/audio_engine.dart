import 'dart:async';

import 'package:just_audio/just_audio.dart';

enum EngineProcessing { idle, loading, ready, completed }

class EngineState {
  const EngineState({required this.playing, required this.processing});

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

abstract class AudioEngine {
  Stream<EngineState> get state;

  Stream<Duration> get position;

  Stream<Duration?> get duration;

  Future<void> load(String url);

  Future<void> play();

  Future<void> pause();

  Future<void> seek(Duration to);

  Future<void> stop();

  Future<void> dispose();
}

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
