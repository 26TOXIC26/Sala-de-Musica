import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/action_log.dart';
import 'server_address.dart';

/// The name under which the address is saved on the device.
const String serverAddressKey = 'server_address';

/// The place where small settings are saved on the device.
///
/// This provider has no value on purpose. `main()` opens the real
/// `SharedPreferences` and puts it here (`overrideWithValue`). A test puts a
/// fake one.
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('Give a SharedPreferences with overrideWithValue.');
});

/// Holds the server address that the app uses right now, and saves changes.
///
/// A `Notifier` is a box with a value (`state`) and the methods that change it.
/// When `state` changes, every widget that watches the box is redrawn.
class ServerAddressNotifier extends Notifier<String> {
  @override
  String build() {
    // The first value of the box: the saved address, or the default one.
    final saved = ref
        .read(sharedPreferencesProvider)
        .getString(serverAddressKey);
    return saved ?? defaultServerAddressForThisDevice();
  }

  /// Saves [address] on the device and starts to use it.
  ///
  /// The page checks the text with `serverAddressError` before it calls this.
  Future<void> save(String address) async {
    await ref
        .read(sharedPreferencesProvider)
        .setString(serverAddressKey, address);
    state = address;
    _logged(address);
  }

  /// Forgets the saved address and goes back to the default one.
  Future<void> useDefault() async {
    await ref.read(sharedPreferencesProvider).remove(serverAddressKey);
    state = defaultServerAddressForThisDevice();
    _logged('$state (the default)');
  }

  /// The new address is an action of the user: it is written in the log of the backend (of the new
  /// server: the client follows the address), see [ActionLog].
  void _logged(String detail) {
    if (!ref.mounted) return;
    ref.read(actionLogProvider).log(ActionNames.server, detail: detail);
  }
}

/// The server address of the app.
///
/// A page reads it with `ref.watch(serverAddressProvider)`. The API client
/// (mini phase 0.9) will read it too.
final serverAddressProvider = NotifierProvider<ServerAddressNotifier, String>(
  ServerAddressNotifier.new,
);
