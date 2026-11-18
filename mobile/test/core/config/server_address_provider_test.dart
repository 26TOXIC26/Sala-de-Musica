import 'package:app/core/config/server_address.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/recording_action_log.dart';

/// A box of providers (like the one of the app) that saves in [preferences].
ProviderContainer _container(SharedPreferences preferences) {
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('with nothing saved, the app uses the default address', () async {
    final container = _container(await fakePreferences());

    expect(
      container.read(serverAddressProvider),
      defaultServerAddressForThisDevice(),
    );
  });

  test('a saved address is the one that the app uses', () async {
    final container = _container(
      await fakePreferences({serverAddressKey: 'http://192.168.1.20:8000'}),
    );

    expect(container.read(serverAddressProvider), 'http://192.168.1.20:8000');
  });

  test('save() keeps the address on the device and uses it', () async {
    final preferences = await fakePreferences();
    final container = _container(preferences);

    await container
        .read(serverAddressProvider.notifier)
        .save('http://192.168.1.20:8000');

    expect(container.read(serverAddressProvider), 'http://192.168.1.20:8000');
    expect(preferences.getString(serverAddressKey), 'http://192.168.1.20:8000');
  });

  test('useDefault() forgets the saved address', () async {
    final preferences = await fakePreferences({
      serverAddressKey: 'http://192.168.1.20:8000',
    });
    final container = _container(preferences);

    await container.read(serverAddressProvider.notifier).useDefault();

    expect(
      container.read(serverAddressProvider),
      defaultServerAddressForThisDevice(),
    );
    expect(preferences.containsKey(serverAddressKey), isFalse);
  });

  test('a new start of the app still has the saved address', () async {
    final preferences = await fakePreferences();
    await _container(preferences)
        .read(serverAddressProvider.notifier)
        .save('http://192.168.1.20:8000');

    // A new container = the app was closed and opened again.
    final secondStart = _container(preferences);

    expect(secondStart.read(serverAddressProvider), 'http://192.168.1.20:8000');
  });

  group('a new address is written in the log of the backend', () {
    Future<(ProviderContainer, RecordingActionLog)> start() async {
      final log = RecordingActionLog();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(await fakePreferences()),
          log.asOverride,
        ],
      );
      addTearDown(container.dispose);
      return (container, log);
    }

    test('save() logs the address', () async {
      final (container, log) = await start();

      await container
          .read(serverAddressProvider.notifier)
          .save('http://192.168.1.20:8000');

      expect(log.actions.single, (
        action: 'settings.server',
        detail: 'http://192.168.1.20:8000',
      ));
    });

    test('useDefault() logs the default address', () async {
      final (container, log) = await start();

      await container.read(serverAddressProvider.notifier).useDefault();

      expect(log.actions.single, (
        action: 'settings.server',
        detail: '${defaultServerAddressForThisDevice()} (the default)',
      ));
    });

    test('reading the address logs nothing', () async {
      final (container, log) = await start();

      container.read(serverAddressProvider);

      expect(log.actions, isEmpty);
    });
  });
}
