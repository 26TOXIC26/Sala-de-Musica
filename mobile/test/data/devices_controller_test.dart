import 'dart:async';
import 'dart:convert';

import 'package:app/core/api/api_client.dart';
import 'package:app/core/api/api_exception.dart';
import 'package:app/core/api/client_info.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:app/data/auth_controller.dart';
import 'package:app/data/auth_session.dart';
import 'package:app/data/device.dart';
import 'package:app/data/devices_controller.dart';
import 'package:app/data/person.dart';
import 'package:app/data/this_device.dart';
import 'package:app/data/token_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_auth_backend.dart';
import '../helpers/memory_token_store.dart';
import '../helpers/pump_app.dart';

// This device and the devices of the user (mini phase 7.4): the random id kept on the
// device, the registration, the list, and giving, taking back and removing.

const _alice = AuthSession(accessToken: 'access-1', refreshToken: 'refresh-1');
const _bob = Person(id: 'u-bob', name: 'Bob Dylan');

Future<ProviderContainer> _start(
  FakeAuthBackend backend, {
  SharedPreferences? preferences,
  ClientInfo info = fakeClientInfo,
}) async {
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(
        preferences ?? await fakePreferences(),
      ),
      clientInfoProvider.overrideWithValue(info),
      httpClientAdapterProvider.overrideWithValue(backend.adapter),
      tokenStoreProvider.overrideWithValue(MemoryTokenStore(_alice)),
    ],
  );
  addTearDown(container.dispose);
  await container.read(authControllerProvider.future);
  return container;
}

/// Starts the app and waits for the list of the devices.
Future<ProviderContainer> _loaded(FakeAuthBackend backend) async {
  final container = await _start(backend);
  container.listen(devicesProvider, (_, _) {});
  await container.read(devicesProvider.future);
  return container;
}

Future<ResponseBody> _serverIsOff(RequestOptions options) async {
  throw DioException.connectionError(
    requestOptions: options,
    reason: 'The server is off (a fake, for the test).',
  );
}

void main() {
  group('the random id of this device', () {
    test(
      'is made once (32 letters), kept in the settings, and read again',
      () async {
        final preferences = await fakePreferences();
        final first = await _start(FakeAuthBackend(), preferences: preferences);
        final id = first.read(deviceClientIdProvider);

        expect(id, matches(RegExp(r'^[0-9a-f]{32}$')));
        expect(preferences.getString(deviceClientIdKey), id);
        first.dispose();
        final again = await _start(FakeAuthBackend(), preferences: preferences);
        expect(again.read(deviceClientIdProvider), id);
      },
    );

    test('the id is kept under the name device_client_id (a new name would '
        'make every device a new one)', () async {
      final preferences = await fakePreferences({
        'device_client_id': 'my-browser_01',
      });
      final app = await _start(FakeAuthBackend(), preferences: preferences);
      expect(app.read(deviceClientIdProvider), 'my-browser_01');
    });

    test('ids are made of the 16 hexadecimal letters only', () async {
      final ids = <String>{};
      for (var n = 0; n < 12; n++) {
        final app = await _start(FakeAuthBackend());
        ids.add(app.read(deviceClientIdProvider));
      }
      expect(ids, hasLength(12));
      for (final id in ids) {
        expect(id, matches(RegExp(r'^[0-9a-f]{32}$')));
      }
    });

    test('two copies of the app get two ids', () async {
      final a = await _start(FakeAuthBackend());
      final b = await _start(FakeAuthBackend());
      expect(
        a.read(deviceClientIdProvider),
        isNot(b.read(deviceClientIdProvider)),
      );
    });

    test('a good saved id is kept; a wrong one is made again', () async {
      for (final (saved, kept) in [
        ('my-browser_01', true),
        ('a' * 64, true),
        ('short', false),
        ('with space 1234', false),
        ('a' * 65, false),
      ]) {
        final preferences = await fakePreferences({deviceClientIdKey: saved});
        final app = await _start(FakeAuthBackend(), preferences: preferences);
        final id = app.read(deviceClientIdProvider);
        expect(id == saved, kept, reason: saved);
        expect(preferences.getString(deviceClientIdKey), id, reason: saved);
      }
    });
  });

  group('this device', () {
    test(
      'registers with its id, its model, its platform and its version',
      () async {
        final backend = FakeAuthBackend();
        final app = await _start(backend);

        final device = await app.read(thisDeviceProvider.future);

        expect(backend.registerBodies, [
          {
            'client_id': app.read(deviceClientIdProvider),
            'name': 'Pixel 8',
            'platform': 'Android',
            'app_version': '0.1.0',
          },
        ]);
        expect(device.id, 'device-1');
        expect(device.name, 'Pixel 8');
        expect(device.clientId, app.read(deviceClientIdProvider));
      },
    );

    test('a long model or platform is cut to what the backend keeps', () async {
      final backend = FakeAuthBackend();
      final app = await _start(
        backend,
        info: ClientInfo(
          platform: ' ${'p' * 30} ',
          deviceModel: 'm' * 150,
          appVersion: 'v' * 25,
        ),
      );

      await app.read(thisDeviceProvider.future);

      final body = backend.registerBodies.single;
      expect(body['name'], 'm' * 100);
      expect(body['platform'], 'p' * 20);
      expect(body['app_version'], 'v' * 20);
    });

    test(
      'the same copy of the app registered again is the same device',
      () async {
        final backend = FakeAuthBackend();
        final preferences = await fakePreferences();
        final first = await _start(backend, preferences: preferences);
        final one = await first.read(thisDeviceProvider.future);
        first.dispose();
        final again = await _start(backend, preferences: preferences);
        final two = await again.read(thisDeviceProvider.future);

        expect(two.id, one.id);
        expect(backend.devices, hasLength(1));
        expect(backend.registerBodies, hasLength(2));
      },
    );

    test('a registration that fails is the problem of the backend', () async {
      final backend = FakeAuthBackend()..registerAnswer = _serverIsOff;
      final app = await _start(backend);

      await expectLater(
        app.read(thisDeviceProvider.future),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.noNetwork,
          ),
        ),
      );
    });
  });

  group('the devices of the user', () {
    test('registers this device first, then loads the list', () async {
      final backend = FakeAuthBackend();
      final app = await _loaded(backend);

      final devices = app.read(devicesProvider).value!;
      expect(devices.map((d) => d.name), ['Pixel 8']);
      final calls = backend.log
          .where((line) => line.contains('devices/'))
          .map((line) => line.split(' ').take(2).join(' '))
          .toList();
      expect(calls, ['POST devices/', 'GET devices/']);
    });

    test(
      'a list that cannot be loaded is an error, and Try again loads it',
      () async {
        var off = true;
        final backend = FakeAuthBackend()
          ..devicesAnswer = (options) async {
            if (off) return _serverIsOff(options);
            return jsonAnswer('[]', 200);
          };
        final container = await _start(backend);
        container.listen(devicesProvider, (_, _) {});
        await expectLater(
          container.read(devicesProvider.future),
          throwsA(isA<ApiException>()),
        );
        expect(container.read(devicesProvider).hasError, isTrue);

        off = false;
        await container.read(devicesProvider.notifier).reload();

        expect(container.read(devicesProvider).value, isEmpty);
        expect(backend.devicesCalls, 2);
        // The registration had worked: it is not made again.
        expect(backend.registerBodies, hasLength(1));
      },
    );

    test('Try again after a failed registration registers again', () async {
      var off = true;
      final backend = FakeAuthBackend();
      backend.registerAnswer = (options) async {
        if (off) return _serverIsOff(options);
        backend.registerAnswer = null;
        return jsonAnswer(
          jsonEncode({'id': 'device-9', 'client_id': 'x', 'name': 'Pixel 8'}),
          201,
        );
      };
      final container = await _start(backend);
      container.listen(devicesProvider, (_, _) {});
      await expectLater(
        container.read(devicesProvider.future),
        throwsA(isA<ApiException>()),
      );

      off = false;
      await container.read(devicesProvider.notifier).reload();

      expect(container.read(devicesProvider).hasValue, isTrue);
      expect(backend.registerBodies, hasLength(2));
    });

    test('Rescan loads the list again', () async {
      final backend = FakeAuthBackend();
      final app = await _loaded(backend);
      backend.devices.add({
        'id': 'device-7',
        'client_id': 'other-browser-01',
        'name': 'Chrome on Linux',
      });

      await app.read(devicesProvider.notifier).reload();

      expect(app.read(devicesProvider).value!.map((d) => d.name), [
        'Pixel 8',
        'Chrome on Linux',
      ]);
      expect(backend.devicesCalls, 2);
    });
  });

  group('giving, taking back, removing', () {
    test('a friend gets the control: it is in the list at once', () async {
      final backend = FakeAuthBackend();
      final app = await _loaded(backend);
      final device = app.read(devicesProvider).value!.single;

      await app
          .read(devicesProvider.notifier)
          .delegate(device, _bob, DeviceScope.songs);

      expect(backend.deviceChanges, ['POST devices/device-1/delegate/']);
      expect(app.read(devicesProvider).value!.single.delegations, const [
        DeviceDelegation(friend: _bob, scope: DeviceScope.songs),
      ]);
    });

    test('a new scope for the same friend replaces it in its place', () async {
      final backend = FakeAuthBackend();
      final app = await _loaded(backend);
      final notifier = app.read(devicesProvider.notifier);
      final device = app.read(devicesProvider).value!.single;
      await notifier.delegate(device, _bob, DeviceScope.songs);
      const dina = Person(
        id: 'u-dina',
        name: 'dina Lopez',
        avatarUrl: 'https://example.com/dina.png',
      );
      await notifier.delegate(device, dina, DeviceScope.full);

      await notifier.delegate(device, _bob, DeviceScope.playback);

      expect(app.read(devicesProvider).value!.single.delegations, const [
        DeviceDelegation(friend: _bob, scope: DeviceScope.playback),
        DeviceDelegation(friend: dina, scope: DeviceScope.full),
      ]);
    });

    test('a person who is not a friend: the sentence of the backend, and '
        'nothing changes', () async {
      final backend = FakeAuthBackend();
      final app = await _loaded(backend);
      final device = app.read(devicesProvider).value!.single;

      await expectLater(
        app
            .read(devicesProvider.notifier)
            .delegate(
              device,
              const Person(id: 'u-x', name: 'X'),
              DeviceScope.full,
            ),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'You can give the control only to an accepted friend.',
          ),
        ),
      );
      expect(app.read(devicesProvider).value!.single.delegations, isEmpty);
    });

    test('Revoke takes the control back', () async {
      final backend = FakeAuthBackend();
      final app = await _loaded(backend);
      final notifier = app.read(devicesProvider.notifier);
      await notifier.delegate(
        app.read(devicesProvider).value!.single,
        _bob,
        DeviceScope.full,
      );

      await notifier.revoke(app.read(devicesProvider).value!.single, _bob);

      expect(
        backend.deviceChanges.last,
        'DELETE devices/device-1/delegate/u-bob/',
      );
      expect(app.read(devicesProvider).value!.single.delegations, isEmpty);
    });

    test('a device is removed from the list', () async {
      final backend = FakeAuthBackend();
      final app = await _loaded(backend);
      backend.devices.add({
        'id': 'device-7',
        'client_id': 'other-browser-01',
        'name': 'Chrome on Linux',
        'delegations': <Object?>[],
      });
      await app.read(devicesProvider.notifier).reload();
      final old = app.read(devicesProvider).value!.last;

      await app.read(devicesProvider.notifier).remove(old);

      expect(backend.deviceChanges, ['DELETE devices/device-7/']);
      expect(app.read(devicesProvider).value!.map((d) => d.name), ['Pixel 8']);
    });

    test('an answer that comes after the list was loaded again is not put in '
        'the new list', () async {
      final backend = FakeAuthBackend();
      final app = await _loaded(backend);
      backend.devices.add({
        'id': 'device-7',
        'client_id': 'other-browser-01',
        'name': 'Chrome on Linux',
        'delegations': [delegationRow('u-bob', 'Bob Dylan', 'FULL')],
      });
      final notifier = app.read(devicesProvider.notifier);
      await notifier.reload();
      final old = app.read(devicesProvider).value!.last;
      final wait = Completer<void>();
      backend.deviceChangeAnswer = (options) =>
          wait.future.then((_) => ResponseBody.fromString('', 204));

      final removing = notifier.remove(old);
      final revoking = notifier.revoke(old, _bob);
      await notifier.reload();
      wait.complete();
      await removing;
      await revoking;

      final device = app.read(devicesProvider).value!.last;
      expect(device.name, 'Chrome on Linux');
      expect(device.delegations, hasLength(1));
    });

    test('a refusal of the backend leaves the list as it was', () async {
      final backend = FakeAuthBackend();
      final app = await _loaded(backend);
      final device = app.read(devicesProvider).value!.single;
      backend.deviceChangeAnswer = _serverIsOff;

      await expectLater(
        app.read(devicesProvider.notifier).remove(device),
        throwsA(isA<ApiException>()),
      );
      await expectLater(
        app.read(devicesProvider.notifier).revoke(device, _bob),
        throwsA(isA<ApiException>()),
      );
      expect(app.read(devicesProvider).value!.single.name, 'Pixel 8');
    });
  });
}
