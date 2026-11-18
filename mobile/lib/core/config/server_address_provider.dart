import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/action_log.dart';
import 'server_address.dart';

const String serverAddressKey = 'server_address';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('Give a SharedPreferences with overrideWithValue.');
});

class ServerAddressNotifier extends Notifier<String> {
  @override
  String build() {
    final saved = ref
        .read(sharedPreferencesProvider)
        .getString(serverAddressKey);
    return saved ?? defaultServerAddressForThisDevice();
  }

  Future<void> save(String address) async {
    await ref
        .read(sharedPreferencesProvider)
        .setString(serverAddressKey, address);
    state = address;
    _logged(address);
  }

  Future<void> useDefault() async {
    await ref.read(sharedPreferencesProvider).remove(serverAddressKey);
    state = defaultServerAddressForThisDevice();
    _logged('$state (the default)');
  }

  void _logged(String detail) {
    if (!ref.mounted) return;
    ref.read(actionLogProvider).log(ActionNames.server, detail: detail);
  }
}

final serverAddressProvider = NotifierProvider<ServerAddressNotifier, String>(
  ServerAddressNotifier.new,
);
