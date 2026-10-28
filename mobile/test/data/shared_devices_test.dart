import 'dart:convert';

import 'package:app/core/api/api_client.dart';
import 'package:app/core/api/api_exception.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:app/core/realtime/link_health.dart';
import 'package:app/core/realtime/socket_link.dart';
import 'package:app/data/auth_controller.dart';
import 'package:app/data/auth_session.dart';
import 'package:app/data/device.dart';
import 'package:app/data/shared_devices.dart';
import 'package:app/data/token_store.dart';
import 'package:app/data/track.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_backend.dart';
import '../helpers/fake_room_socket.dart';
import '../helpers/memory_token_store.dart';
import '../helpers/pump_app.dart';

// The devices that friends gave to the user (mini phase 7.5): the list, the commands,
// and the socket of each one.

const _login = AuthSession(accessToken: 'access-1', refreshToken: 'refresh-1');

const _song = {
  'track_id': '1',
  'title': 'Midnight City',
  'artist': 'M83',
  'preview_audio_url': 'https://cdnt-preview.dzcdn.net/api/1/1/song.mp3',
  'duration_sec': 243,
};

class _App {
  _App(this.container, this.backend, this.sockets);

  final ProviderContainer container;
  final FakeAuthBackend backend;
  final FakeRoomSockets sockets;

  List<SharedDevice> get devices =>
      container.read(sharedDevicesProvider).value!;
  SharedDevicesController get notifier =>
      container.read(sharedDevicesProvider.notifier);
}

Future<_App> _start({FakeAuthBackend? backend, FakeWait? wait}) async {
  final fake = backend ?? FakeAuthBackend();
  final sockets = FakeRoomSockets();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(await fakePreferences()),
      clientInfoProvider.overrideWithValue(fakeClientInfo),
      httpClientAdapterProvider.overrideWithValue(fake.adapter),
      tokenStoreProvider.overrideWithValue(MemoryTokenStore(_login)),
      sockets.override,
      (wait ?? FakeWait()).override,
    ],
  );
  addTearDown(container.dispose);
  await container.read(authControllerProvider.future);
  container.listen(sharedDevicesProvider, (_, _) {});
  try {
    await container.read(sharedDevicesProvider.future);
  } catch (_) {
    // A test looks at the problem.
  }
  return _App(container, fake, sockets);
}

FakeAuthBackend _withTwo() => FakeAuthBackend()
  ..sharedDevices = [
    sharedDeviceRow(
      id: 'd-bob',
      name: 'Bob phone',
      online: true,
      nowPlaying: {'track': _song, 'playing': true},
    ),
    sharedDeviceRow(
      id: 'd-dina',
      name: 'Dina laptop',
      ownerId: 'u-dina',
      ownerName: 'dina Lopez',
      scope: 'PLAYBACK',
    ),
  ];

Future<ResponseBody> _serverIsOff(RequestOptions options) async {
  throw DioException.connectionError(
    requestOptions: options,
    reason: 'The server is off (a fake, for the test).',
  );
}

void main() {
  group('the list', () {
    test('loads the devices of the friends', () async {
      final app = await _start(backend: _withTwo());

      expect(app.devices.map((d) => (d.name, d.owner.name, d.scope)), const [
        ('Bob phone', 'Bob Dylan', DeviceScope.full),
        ('Dina laptop', 'dina Lopez', DeviceScope.playback),
      ]);
      expect(app.devices.first.nowPlaying!.playing, isTrue);
      expect(app.backend.sharedCalls, 1);
    });

    test(
      'a list that cannot be loaded is an error, and reload loads it',
      () async {
        var off = true;
        final backend = _withTwo();
        backend.sharedAnswer = (options) async {
          if (off) return _serverIsOff(options);
          return jsonAnswer(jsonEncode(backend.sharedDevices), 200);
        };
        final app = await _start(backend: backend);
        expect(app.container.read(sharedDevicesProvider).hasError, isTrue);

        off = false;
        await app.notifier.reload();

        expect(app.devices, hasLength(2));
        expect(backend.sharedCalls, 2);
      },
    );

    test('an answer that is not a list is a problem', () async {
      final backend = FakeAuthBackend()
        ..sharedAnswer = (options) async => jsonAnswer('{"oops": 1}', 200);
      final app = await _start(backend: backend);

      final value = app.container.read(sharedDevicesProvider);
      expect(value.hasError, isTrue);
      expect(value.error, isA<ApiException>());
    });

    test(
      'apply changes the state of one device; forget takes it out',
      () async {
        final app = await _start(backend: _withTwo());

        app.notifier.apply(
          'd-bob',
          isOnline: true,
          nowPlaying: const NowPlaying(track: null, playing: false),
        );
        expect(
          app.devices.first.nowPlaying,
          const NowPlaying(track: null, playing: false),
        );
        expect(app.devices.last.isOnline, isFalse);

        app.notifier.forget('d-bob');
        expect(app.devices.map((d) => d.id), ['d-dina']);
      },
    );
  });

  group('the commands', () {
    test('play, pause and a song go to the backend', () async {
      final app = await _start(backend: _withTwo());
      final bob = app.devices.first;

      await app.notifier.command(bob, 'pause');
      await app.notifier.command(bob, 'play');
      await app.notifier.command(
        bob,
        'play_track',
        track: Track.fromAnswer(_song),
      );

      expect(app.backend.commands, [
        {'device': 'd-bob', 'action': 'pause'},
        {'device': 'd-bob', 'action': 'play'},
        {'device': 'd-bob', 'action': 'play_track', 'track': _song},
      ]);
    });

    test('a refusal is the sentence of the backend', () async {
      final backend = _withTwo()
        ..commandAnswer = (options) async =>
            jsonAnswer('{"error": "This device is not connected."}', 409);
      final app = await _start(backend: backend);

      await expectLater(
        app.notifier.command(app.devices.first, 'pause'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'This device is not connected.',
          ),
        ),
      );
      expect(backend.sharedCalls, 1, reason: 'a 409 does not load the list');
    });

    test(
      'a device that is not shared any more (404): the list loads again',
      () async {
        final backend = _withTwo();
        final app = await _start(backend: backend);
        final bob = app.devices.first;
        backend.sharedDevices.removeAt(0);

        await expectLater(
          app.notifier.command(
            SharedDevice(
              id: 'd-gone',
              name: bob.name,
              owner: bob.owner,
              scope: bob.scope,
            ),
            'pause',
          ),
          throwsA(isA<ApiException>()),
        );
        await pumpEventQueue();

        expect(backend.sharedCalls, 2);
        expect(app.devices.map((d) => d.id), ['d-dina']);
      },
    );
  });

  group('the socket of a device of a friend', () {
    Future<_App> withLink() async {
      final app = await _start(backend: _withTwo());
      app.container.listen(sharedDeviceLinkProvider('d-bob'), (_, _) {});
      await pumpEventQueue();
      app.sockets.last.open();
      await pumpEventQueue();
      return app;
    }

    test('it listens to the device (not as its player)', () async {
      final app = await withLink();

      final address = app.sockets.last.address;
      expect(address.path, '/ws/devices/d-bob/');
      expect(address.queryParameters, {'token': 'access-1'});
      expect(
        app.container.read(sharedDeviceLinkProvider('d-bob')),
        RoomLinkStatus.live,
      );
    });

    test('STATE: the card follows what the device plays', () async {
      final app = await withLink();

      app.sockets.last.receive(
        jsonEncode({
          'type': 'STATE',
          'online': true,
          'now_playing': {'track': _song, 'playing': false},
        }),
      );
      await pumpEventQueue();
      expect(app.devices.first.nowPlaying!.playing, isFalse);
      expect(app.devices.first.isOnline, isTrue);

      app.sockets.last.receive(
        jsonEncode({'type': 'STATE', 'online': false, 'now_playing': null}),
      );
      await pumpEventQueue();
      expect(app.devices.first.isOnline, isFalse);
      expect(app.devices.first.nowPlaying, isNull);
    });

    for (final type in ['REVOKED', 'REMOVED']) {
      test('$type: the device leaves the list', () async {
        final app = await withLink();

        app.sockets.last.receive(jsonEncode({'type': type}));
        await pumpEventQueue();

        expect(app.devices.map((d) => d.id), ['d-dina']);
      });
    }

    test('lost: it never shows Reconnecting…', () async {
      final app = await withLink();

      app.sockets.last.lose();
      await pumpEventQueue();

      expect(
        app.container.read(sharedDeviceLinkProvider('d-bob')),
        RoomLinkStatus.reconnecting,
      );
      expect(app.container.read(linkHealthProvider).anyLost, isFalse);
    });

    test('closed with the page: its live socket closes', () async {
      final app = await _start(backend: _withTwo());
      final listening = app.container.listen(
        sharedDeviceLinkProvider('d-bob'),
        (_, _) {},
      );
      await pumpEventQueue();
      app.sockets.last.open();
      await pumpEventQueue();
      expect(app.sockets.last.closed, isFalse);

      listening.close();
      await pumpEventQueue();

      expect(app.sockets.last.closed, isTrue);
    });

    test('a message that is not right is ignored', () async {
      final app = await withLink();

      for (final text in [
        'nope',
        '[1]',
        '{"type": "COMMAND", "action": "play"}',
      ]) {
        app.sockets.last.receive(text);
        await pumpEventQueue();
      }

      expect(app.devices, hasLength(2));
      expect(app.devices.first.nowPlaying!.playing, isTrue);
    });

    test('when it comes back after a loss, the list loads again', () async {
      final wait = FakeWait();
      final app = await _start(backend: _withTwo(), wait: wait);
      app.container.listen(sharedDeviceLinkProvider('d-bob'), (_, _) {});
      await pumpEventQueue();
      app.sockets.last.open();
      await pumpEventQueue();

      app.sockets.last.lose();
      await pumpEventQueue();
      expect(
        app.container.read(sharedDeviceLinkProvider('d-bob')),
        RoomLinkStatus.reconnecting,
      );
      wait.finish(const Duration(seconds: 1));
      await pumpEventQueue();

      expect(app.backend.sharedCalls, 2);
      expect(app.sockets.sockets, hasLength(2));
    });
  });
}
