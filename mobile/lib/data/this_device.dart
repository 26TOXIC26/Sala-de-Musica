import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderException;

import '../core/api/api_client.dart';
import '../core/config/server_address_provider.dart';
import 'device.dart';
import 'devices_repository.dart';
import 'my_profile_controller.dart';

const deviceClientIdKey = 'device_client_id';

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

final _goodId = RegExp(r'^[A-Za-z0-9_-]{8,64}$');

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
