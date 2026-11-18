import 'dart:async';
import 'dart:convert';

import 'package:app/core/api/api_client.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:app/core/realtime/link_health.dart';
import 'package:app/core/realtime/socket_link.dart';
import 'package:app/data/auth_controller.dart';
import 'package:app/data/auth_session.dart';
import 'package:app/data/device_link.dart';
import 'package:app/data/player_controller.dart';
import 'package:app/data/token_store.dart';
import 'package:app/data/track.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_audio_engine.dart';
import '../helpers/fake_auth_backend.dart';
import '../helpers/fake_room_socket.dart';
import '../helpers/memory_token_store.dart';
import '../helpers/pump_app.dart';
import '../helpers/recording_action_log.dart';

// The player socket of this device (mini phase 7.5): it opens after the registration,
// it obeys the commands with the player of the app, and it tells what it plays.

const _login = AuthSession(accessToken: 'access-1', refreshToken: 'refresh-1');

const _song = {
  'track_id': '3135556',
  'title': 'Harder, Better, Faster, Stronger',
  'artist': 'Daft Punk',
  'album_art_url': 'https://cdn-images.dzcdn.net/images/cover/1/500x500.jpg',
  'preview_audio_url': 'https://cdnt-preview.dzcdn.net/api/1/1/song.mp3',
  'duration_sec': 224,
};

class _App {
  _App(this.container, this.backend, this.sockets, this.engine);

  final ProviderContainer container;
  final FakeAuthBackend backend;
  final FakeRoomSockets sockets;
  final FakeAudioEngine engine;

  RoomLinkStatus get status => container.read(deviceLinkProvider);
  PlayerState get player => container.read(playerControllerProvider);

  /// What the app sent on the socket [index], read as JSON.
  List<Object?> sent([int index = 0]) =>
      sockets.sockets[index].sent.map(jsonDecode).toList();

  /// The server sends [message] on the last socket.
  Future<void> receive(Map<String, Object?> message) async {
    sockets.last.receive(jsonEncode(message));
    await pumpEventQueue();
  }
}

Future<_App> _start({bool signedIn = true, RecordingActionLog? log}) async {
  final backend = FakeAuthBackend();
  final sockets = FakeRoomSockets();
  final wait = FakeWait();
  final engine = FakeAudioEngine();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(await fakePreferences()),
      clientInfoProvider.overrideWithValue(fakeClientInfo),
      httpClientAdapterProvider.overrideWithValue(backend.adapter),
      tokenStoreProvider.overrideWithValue(
        MemoryTokenStore(signedIn ? _login : null),
      ),
      audioEngineProvider.overrideWithValue(engine),
      sockets.override,
      wait.override,
      ?log?.asOverride,
    ],
  );
  addTearDown(container.dispose);
  await container.read(authControllerProvider.future);
  container.listen(deviceLinkProvider, (_, _) {});
  // The check of the login, the registration and its answer come first.
  for (var i = 0; i < 40 && sockets.sockets.isEmpty; i++) {
    await pumpEventQueue();
  }
  return _App(container, backend, sockets, engine);
}

/// Starts the app, and the server opens the player socket.
Future<_App> _live() async {
  final app = await _start();
  app.sockets.last.open();
  await pumpEventQueue();
  return app;
}

void main() {
  test('nobody logged in: no registration, no socket', () async {
    final app = await _start(signedIn: false);

    expect(app.backend.registerBodies, isEmpty);
    expect(app.sockets.sockets, isEmpty);
    expect(app.status, RoomLinkStatus.connecting);
    // Not even the profile is asked for.
    expect(
      app.backend.log.where((line) => line.contains('users/me/')),
      isEmpty,
    );
  });

  test('a lost player socket never shows Reconnecting…', () async {
    final app = await _live();

    app.sockets.last.lose();
    await pumpEventQueue();

    expect(app.status, RoomLinkStatus.reconnecting);
    expect(app.container.read(linkHealthProvider).anyLost, isFalse);
  });

  test(
    'play while it plays: nothing more; pause while it loads: it stops',
    () async {
      final app = await _live();
      // The preview is still being fetched: the engine holds the loading.
      app.engine.loadGate = Completer<void>();
      await app.receive({
        'type': 'COMMAND',
        'action': 'play_track',
        'track': _song,
      });
      expect(app.player.status, PlayStatus.loading);

      await app.receive({'type': 'COMMAND', 'action': 'pause', 'track': null});
      expect(app.engine.pauses, 1);
      app.engine.loadGate!.complete();
      app.engine.loadGate = null;
      await pumpEventQueue();

      await app.receive({
        'type': 'COMMAND',
        'action': 'play_track',
        'track': _song,
      });
      app.engine.ready();
      await pumpEventQueue();
      expect(app.player.status, PlayStatus.playing);
      final plays = app.engine.plays;
      await app.receive({'type': 'COMMAND', 'action': 'play', 'track': null});
      expect(app.engine.plays, plays);
    },
  );

  test(
    'logged in: the device registers, then its player socket opens',
    () async {
      final app = await _start();

      expect(app.backend.registerBodies, hasLength(1));
      final address = app.sockets.last.address;
      expect(address.scheme, 'ws');
      expect(address.path, '/ws/devices/device-1/');
      expect(address.queryParameters, {'token': 'access-1', 'player': '1'});
      expect(app.status, RoomLinkStatus.connecting);
      app.sockets.last.open();
      await pumpEventQueue();
      expect(app.status, RoomLinkStatus.live);
    },
  );

  test('live: it says at once that nothing plays', () async {
    final app = await _live();

    expect(app.sent(), [
      {
        'action': 'state',
        'now_playing': {'track': null, 'playing': false},
      },
    ]);
  });

  test('play_track starts the song; the state says it plays', () async {
    final app = await _live();

    await app.receive({
      'type': 'COMMAND',
      'action': 'play_track',
      'track': _song,
      'by': {'id': 'u-bob', 'display_name': 'Bob Dylan'},
    });

    expect(app.engine.loads, [_song['preview_audio_url']]);
    expect(app.player.track, Track.fromAnswer(_song));
    final last = app.sent().last! as Map;
    expect(last['action'], 'state');
    expect(last['now_playing'], {
      'track': {
        'track_id': '3135556',
        'title': 'Harder, Better, Faster, Stronger',
        'artist': 'Daft Punk',
        'album_art_url':
            'https://cdn-images.dzcdn.net/images/cover/1/500x500.jpg',
        'preview_audio_url': 'https://cdnt-preview.dzcdn.net/api/1/1/song.mp3',
        'duration_sec': 224,
      },
      'playing': true,
    });
  });

  test(
    'pause, then play: the player follows, and each change is told once',
    () async {
      final app = await _live();
      await app.receive({
        'type': 'COMMAND',
        'action': 'play_track',
        'track': _song,
      });
      app.engine.ready();
      await pumpEventQueue();
      expect(app.player.status, PlayStatus.playing);
      final before = app.sent().length;

      await app.receive({'type': 'COMMAND', 'action': 'pause', 'track': null});
      expect(app.engine.pauses, 1);
      expect(app.player.status, PlayStatus.paused);
      expect(
        ((app.sent().last! as Map)['now_playing'] as Map)['playing'],
        isFalse,
      );

      await app.receive({'type': 'COMMAND', 'action': 'play', 'track': null});
      expect(app.player.status, PlayStatus.playing);
      expect(
        ((app.sent().last! as Map)['now_playing'] as Map)['playing'],
        isTrue,
      );
      // Only the changes: the same state is never sent twice in a row.
      final states = app.sent().skip(before).map(jsonEncode).toList();
      for (var i = 1; i < states.length; i++) {
        expect(states[i], isNot(states[i - 1]));
      }
    },
  );

  test(
    'play with nothing loaded, or pause when nothing plays: nothing',
    () async {
      final app = await _live();

      await app.receive({'type': 'COMMAND', 'action': 'play', 'track': null});
      await app.receive({'type': 'COMMAND', 'action': 'pause', 'track': null});

      expect(app.engine.plays, 0);
      expect(app.engine.pauses, 0);
      expect(app.player.status, PlayStatus.idle);
    },
  );

  test('a message that is not right is ignored', () async {
    final app = await _live();

    app.sockets.last.receive('not json');
    await pumpEventQueue();
    for (final message in [
      ['a', 'list'],
      {'type': 'COMMAND', 'action': 'skip'},
      {'type': 'COMMAND', 'action': 'play_track', 'track': 'nope'},
      {'type': 'STATE', 'online': true, 'now_playing': null},
    ]) {
      app.sockets.last.receive(jsonEncode(message));
      await pumpEventQueue();
    }

    expect(app.engine.loads, isEmpty);
    expect(app.status, RoomLinkStatus.live);
    expect(app.sent(), hasLength(1));
  });

  test(
    'REMOVED: the device registers again and the socket starts again',
    () async {
      final app = await _live();
      app.backend.devices.clear();

      await app.receive({'type': 'REMOVED'});
      // The server closes the socket after REMOVED.
      app.sockets.last.lose();
      for (var i = 0; i < 40 && app.sockets.sockets.length < 2; i++) {
        await pumpEventQueue();
      }

      expect(app.backend.registerBodies, hasLength(2));
      expect(app.sockets.sockets, hasLength(2));
      expect(app.sockets.sockets.first.closed, isTrue);
      // The new registration is a new device: the socket goes to its id.
      expect(app.sockets.last.address.path, '/ws/devices/device-2/');
      expect(app.sockets.last.address.queryParameters['player'], '1');
    },
  );

  test('a song without a preview is told as no song', () {
    const state = PlayerState(
      track: Track(id: '1', title: 'A', artist: 'B'),
      status: PlayStatus.paused,
    );
    expect(nowPlayingBody(state), {'track': null, 'playing': false});
    expect(
      nowPlayingBody(
        const PlayerState(
          track: Track(
            id: '1',
            title: 'A',
            artist: 'B',
            previewUrl: 'https://cdnt-preview.dzcdn.net/a.mp3',
          ),
          status: PlayStatus.loading,
        ),
      )['playing'],
      isTrue,
    );
  });

  test('the commands of a friend are not actions of this user: they are not in its log (the call of the friend is)', () async {
    final log = RecordingActionLog();
    final app = await _start(log: log);
    app.sockets.last.open();
    await pumpEventQueue();

    await app.receive({
      'type': 'COMMAND',
      'action': 'play_track',
      'track': _song,
    });
    app.engine.ready();
    await pumpEventQueue();
    await app.receive({'type': 'COMMAND', 'action': 'pause', 'track': null});
    await app.receive({'type': 'COMMAND', 'action': 'play', 'track': null});

    expect(app.engine.pauses, 1);
    expect(app.player.status, PlayStatus.playing);
    expect(log.actions, isEmpty);
  });
}
