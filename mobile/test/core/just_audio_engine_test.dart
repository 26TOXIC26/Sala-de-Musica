import 'dart:async';

import 'package:app/core/audio/audio_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio_platform_interface/just_audio_platform_interface.dart';

// The real engine on a fake platform (mini phase 3.3): no sound, no phone. It tests
// how JustAudioEngine uses just_audio, which is where the web bug was.

class _FakePlayer extends AudioPlayerPlatform {
  _FakePlayer(super.id, this.platform);

  final _FakePlatform platform;
  final _events = StreamController<PlaybackEventMessage>.broadcast();

  @override
  Stream<PlaybackEventMessage> get playbackEventMessageStream => _events.stream;

  void _emit(ProcessingStateMessage state, {Duration? duration}) {
    _events.add(
      PlaybackEventMessage(
        processingState: state,
        updateTime: DateTime.now(),
        updatePosition: Duration.zero,
        bufferedPosition: Duration.zero,
        duration: duration,
        icyMetadata: null,
        currentIndex: 0,
        androidAudioSessionId: null,
      ),
    );
  }

  @override
  Future<LoadResponse> load(LoadRequest request) async {
    final message = request.audioSourceMessage;
    platform.loadedAddresses.add(_firstAddress(message));
    _emit(ProcessingStateMessage.ready, duration: const Duration(seconds: 30));
    return LoadResponse(duration: const Duration(seconds: 30));
  }

  String _firstAddress(AudioSourceMessage message) {
    if (message is UriAudioSourceMessage) return message.uri;
    if (message is ConcatenatingAudioSourceMessage) {
      return _firstAddress(message.children.first);
    }
    return '?';
  }

  @override
  Future<PlayResponse> play(PlayRequest request) async {
    platform.plays++;
    return PlayResponse();
  }

  @override
  Future<PauseResponse> pause(PauseRequest request) async {
    platform.pauses++;
    return PauseResponse();
  }

  @override
  Future<SeekResponse> seek(SeekRequest request) async {
    platform.seeks.add(request.position ?? Duration.zero);
    return SeekResponse();
  }

  // just_audio sets these when it makes a platform player.
  @override
  Future<SetVolumeResponse> setVolume(SetVolumeRequest request) async =>
      SetVolumeResponse();

  @override
  Future<SetSpeedResponse> setSpeed(SetSpeedRequest request) async =>
      SetSpeedResponse();

  @override
  Future<SetPitchResponse> setPitch(SetPitchRequest request) async =>
      SetPitchResponse();

  @override
  Future<SetSkipSilenceResponse> setSkipSilence(
    SetSkipSilenceRequest request,
  ) async => SetSkipSilenceResponse();

  @override
  Future<SetLoopModeResponse> setLoopMode(SetLoopModeRequest request) async =>
      SetLoopModeResponse();

  @override
  Future<SetShuffleModeResponse> setShuffleMode(
    SetShuffleModeRequest request,
  ) async => SetShuffleModeResponse();

  @override
  Future<DisposeResponse> dispose(DisposeRequest request) async {
    platform.disposedPlayers++;
    await _events.close();
    return DisposeResponse();
  }
}

class _FakePlatform extends JustAudioPlatform {
  /// How many platform players were made, and let go.
  int inits = 0;
  int disposedPlayers = 0;

  /// The first address of each load, in order.
  final List<String> loadedAddresses = [];
  int plays = 0;
  int pauses = 0;
  final List<Duration> seeks = [];

  @override
  Future<AudioPlayerPlatform> init(InitRequest request) async {
    inits++;
    return _FakePlayer(request.id, this);
  }

  @override
  Future<DisposePlayerResponse> disposePlayer(
    DisposePlayerRequest request,
  ) async {
    disposedPlayers++;
    return DisposePlayerResponse();
  }

  @override
  Future<DisposeAllPlayersResponse> disposeAllPlayers(
    DisposeAllPlayersRequest request,
  ) async {
    return DisposeAllPlayersResponse();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _FakePlatform platform;
  late JustAudioEngine engine;

  setUp(() {
    platform = _FakePlatform();
    JustAudioPlatform.instance = platform;
    engine = JustAudioEngine();
  });

  test('load gives the address to just_audio', () async {
    await engine.load('https://example.com/one.mp3');

    expect(platform.loadedAddresses, ['https://example.com/one.mp3']);
  });

  test('a second load gives the second address (it must not play the first '
      'song again: on the web just_audio keeps the first source in a cache '
      'unless the platform player is made again)', () async {
    await engine.load('https://example.com/one.mp3');
    await engine.load('https://example.com/two.mp3');

    expect(platform.loadedAddresses, [
      'https://example.com/one.mp3',
      'https://example.com/two.mp3',
    ]);
    // The platform player of the first song was let go, and a new one was made.
    expect(platform.inits, 2);
  });

  test('play, pause and seek go to the platform', () async {
    await engine.load('https://example.com/one.mp3');

    unawaited(engine.play());
    await pumpEventQueue();
    await engine.pause();
    await engine.seek(const Duration(seconds: 5));

    expect(platform.plays, 1);
    expect(platform.pauses, greaterThanOrEqualTo(1));
    expect(platform.seeks, contains(const Duration(seconds: 5)));
  });

  test('the state stream says ready after a load', () async {
    final states = <EngineState>[];
    final subscription = engine.state.listen(states.add);

    await engine.load('https://example.com/one.mp3');
    await pumpEventQueue();
    await subscription.cancel();

    expect(states.last.processing, EngineProcessing.ready);
    expect(states.last.playing, isFalse);
  });

  test('the duration stream says the length of the sound', () async {
    final lengths = <Duration?>[];
    final subscription = engine.duration.listen(lengths.add);

    await engine.load('https://example.com/one.mp3');
    await pumpEventQueue();
    await subscription.cancel();

    expect(lengths.whereType<Duration>().last, const Duration(seconds: 30));
  });

  test('stop and dispose let the platform player go', () async {
    await engine.load('https://example.com/one.mp3');

    await engine.stop();
    await engine.dispose();

    expect(platform.disposedPlayers, greaterThanOrEqualTo(1));
  });
}
