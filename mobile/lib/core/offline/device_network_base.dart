/// What the app asks of the network of the **device** (bonus VI.4, *Offline Mode*): has it a network
/// at all? The WiFi or the mobile data is on, the phone is not in airplane mode; in a browser,
/// `navigator.onLine`.
///
/// It is not the same question as *does the server answer?* A backend on the same computer as the app
/// (a developer, an evaluator on a laptop) still answers with the WiFi off; the user says *offline*
/// all the same, so the app follows the network of the device too.
///
/// Only the web has a real one for now ([makeDeviceNetwork] in `device_network_web.dart`): a phone
/// that loses its network closes its sockets, and the live connection sees it. Every other build
/// says that the device is online and never changes.
abstract class DeviceNetwork {
  /// Does the device have a network now?
  bool get online;

  /// Tells each time that it changes (`true`: the network is back).
  Stream<bool> get changes;

  /// Stops listening.
  void dispose();
}
