import 'package:app/core/audio/audio_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';

// What the state of just_audio means for the app (mini phase 3.3). (The real player
// needs a phone: only this small translation is tested.)

void main() {
  group('engineStateOf', () {
    test('idle', () {
      expect(
        engineStateOf(PlayerState(false, ProcessingState.idle)),
        const EngineState(playing: false, processing: EngineProcessing.idle),
      );
    });

    test('loading and buffering are both loading', () {
      expect(
        engineStateOf(PlayerState(false, ProcessingState.loading)).processing,
        EngineProcessing.loading,
      );
      expect(
        engineStateOf(PlayerState(true, ProcessingState.buffering)).processing,
        EngineProcessing.loading,
      );
    });

    test('ready, playing or not', () {
      expect(
        engineStateOf(PlayerState(true, ProcessingState.ready)),
        const EngineState(playing: true, processing: EngineProcessing.ready),
      );
      expect(
        engineStateOf(PlayerState(false, ProcessingState.ready)),
        const EngineState(playing: false, processing: EngineProcessing.ready),
      );
    });

    test('completed (just_audio keeps playing true until a pause)', () {
      expect(
        engineStateOf(PlayerState(true, ProcessingState.completed)),
        const EngineState(
          playing: true,
          processing: EngineProcessing.completed,
        ),
      );
    });

    test('the playing flag is passed on as it is, in every state', () {
      for (final processing in ProcessingState.values) {
        expect(engineStateOf(PlayerState(true, processing)).playing, isTrue);
        expect(engineStateOf(PlayerState(false, processing)).playing, isFalse);
      }
    });
  });

  group('EngineState', () {
    test('equal when both parts are equal; each part counts', () {
      const base = EngineState(
        playing: true,
        processing: EngineProcessing.ready,
      );
      expect(
        base,
        const EngineState(playing: true, processing: EngineProcessing.ready),
      );
      expect(
        base.hashCode,
        const EngineState(
          playing: true,
          processing: EngineProcessing.ready,
        ).hashCode,
      );
      expect(
        base,
        isNot(
          const EngineState(playing: false, processing: EngineProcessing.ready),
        ),
      );
      expect(
        base,
        isNot(
          const EngineState(playing: true, processing: EngineProcessing.idle),
        ),
      );
    });

    test('toString says both parts', () {
      expect(
        const EngineState(
          playing: true,
          processing: EngineProcessing.ready,
        ).toString(),
        'EngineState(playing: true, EngineProcessing.ready)',
      );
    });
  });
}
