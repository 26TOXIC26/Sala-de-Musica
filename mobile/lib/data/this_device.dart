import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderException;

import '../core/api/api_client.dart';
import '../core/config/server_address_provider.dart';
import 'device.dart';
import 'devices_repository.dart';
import 'my_profile_controller.dart';

/// The key of the random id of this device in the settings of the app.
const deviceClientIdKey = 'device_client_id';

/// The random id of this copy of the app (plan.md 5.11): made at the first start, 32
/// letters from a secure random source, and kept in the settings, so the device stays
/// the same device after a restart or another login. (A private window of a browser
/// forgets it: it is a new device each time.)
final deviceClientIdProvider = Provider<String>((ref) {
  final preferences = ref.watch(sharedPreferencesProvider);
  final saved = preferences.getString(deviceClientIdKey);
  if (saved != null && _goodId.hasMatch(saved)) return saved;
  final random = Random.secure();
  const letters = '0123456789abcdef';
  final id = List.generate(
    32,
    (_) => letters[random.nextInt(letters.length)],
  ).join();
  preferences.setString(deviceClientIdKey, id);
  return id;
});

/// What the backend accepts as a client id.
final _goodId = RegExp(r'^[A-Za-z0-9_-]{8,64}$');

/// This device, registered for the user who is logged in (`POST devices/`). It
/// registers again when the user changes (another login makes the profile load
/// again) or the server address changes. `retry: null` as for the profile: a problem
/// is shown at once, and *Try again* registers again.
final thisDeviceProvider = FutureProvider<Device>(
  retry: (retryCount, error) => null,
  (ref) async {
    await waitForProvider(
      ref.watch(myProfileProvider.selectAsync((profile) => profile.id)),
    );
    return ref
        .watch(devicesRepositoryProvider)
        .register(
          clientId: ref.watch(deviceClientIdProvider),
          info: ref.watch(clientInfoProvider),
        );
  },
);

/// Waits for [future], a value of another provider. Riverpod 3 wraps the problem of
/// that provider in a [ProviderException]; the pages want the problem itself (an
/// `ApiException`), like `FriendsController` does.
Future<T> waitForProvider<T>(Future<T> future) async {
  try {
    return await future;
  } on ProviderException catch (problem) {
    var inner = problem;
    while (inner.exception is ProviderException) {
      inner = inner.exception as ProviderException;
    }
    Error.throwWithStackTrace(inner.exception, inner.stackTrace);
  }
}
