import 'package:app/core/config/server_address_provider.dart';
import 'package:app/core/offline/device_network.dart';
import 'package:app/core/offline/server_reachability.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_connection.dart';
import '../../helpers/pump_app.dart';

// The app follows the network of the device (bonus VI.4, *Offline Mode*): the WiFi turned off is
// *offline*, even if the server is on the same computer and still answers.

class _World {
  _World(this.container, this.device, this.server);

  final ProviderContainer container;
  final FakeDeviceNetwork device;
  final FakeHealthServer server;

  Reachability get state => container.read(serverReachabilityProvider);

  /// Starts the watcher, as the strip at the edge of the app does.
  DeviceWatcher start() => container.read(deviceWatcherProvider);

  Future<void> settle() async {
    for (var i = 0; i < 4; i++) {
      await pumpEventQueue();
    }
  }
}

Future<_World> _start({bool online = true}) async {
  final device = FakeDeviceNetwork(online: online);
  final server = FakeHealthServer();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(await fakePreferences()),
      device.asOverride,
      ...server.overrides,
    ],
  );
  addTearDown(container.dispose);
  return _World(container, device, server);
}

void main() {
  test('a device with a network leaves the app online', () async {
    final world = await _start();

    world.start();
    await world.settle();

    expect(world.state.online, isTrue);
  });

  test(
    'a device that has no network at the start makes the app offline at once',
    () async {
      final world = await _start(online: false);

      // The first look comes right after the provider is built (a provider may not change another
      // one while it is built).
      world.start();
      await pumpEventQueue();

      expect(world.state.offline, isTrue);
      expect(world.state.deviceOnline, isFalse);
      expect(world.server.asked, isEmpty, reason: 'there is no use to ask');
    },
  );

  test(
    'the WiFi turned off is offline, though the server still answers',
    () async {
      final world = await _start();
      world.start();
      await world.settle();

      world.device.turn(on: false);
      await world.settle();

      expect(world.state.offline, isTrue);
      expect(world.state.serverUp, isTrue);
      expect(world.server.missed, 0);
    },
  );

  test(
    'the WiFi turned on again is online, after one question to the server',
    () async {
      final world = await _start();
      world.start();
      world.device.turn(on: false);
      await world.settle();
      world.server.asked.clear();

      world.device.turn(on: true);
      await world.settle();

      expect(world.state.online, isTrue);
      expect(world.server.asked, ['GET health/']);
    },
  );

  test(
    'the network that is back but cannot reach the server is still offline',
    () async {
      final world = await _start();
      world.start();
      world.device.turn(on: false);
      await world.settle();

      world.server.there = false;
      world.device.turn(on: true);
      await world.settle();

      expect(world.state.deviceOnline, isTrue);
      expect(world.state.offline, isTrue);
    },
  );

  test(
    'a network that comes and goes again and again follows it to the end',
    () async {
      final world = await _start();
      world.start();
      final heard = <bool>[];
      world.container.listen(
        serverReachabilityProvider,
        (_, next) => heard.add(next.online),
      );

      for (var i = 0; i < 4; i++) {
        world.device.turn(on: false);
        world.device.turn(on: true);
        await world.settle();
      }

      expect(world.state.online, isTrue);
      expect(heard, [false, true, false, true, false, true, false, true]);
    },
  );

  test(
    'refresh reads the device again (a browser tab that slept said nothing)',
    () async {
      final world = await _start();
      final watcher = world.start();
      await world.settle();

      world.device.changeQuietly(on: false);
      expect(world.state.online, isTrue, reason: 'nobody told the app');
      watcher.refresh();
      expect(world.state.offline, isTrue);

      world.device.changeQuietly(on: true);
      watcher.refresh();
      await world.settle();
      expect(world.state.online, isTrue);
    },
  );

  test('when the container is gone the watcher stops listening', () async {
    final world = await _start();
    world.start();
    await world.settle();
    expect(world.device.listeners, 1);

    world.container.dispose();
    await world.settle();

    expect(world.device.listeners, 0);
    // The device may still talk: nothing happens, nothing throws.
    world.device.turn(on: false);
  });
}
