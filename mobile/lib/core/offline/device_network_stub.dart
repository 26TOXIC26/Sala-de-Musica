import 'dart:async';

import 'device_network_base.dart';

/// The device of a phone, a computer or a test: the app does not look at its network (the live
/// connection sees a network that goes away). It is online, and it never changes.
DeviceNetwork makeDeviceNetwork() => _AlwaysOnline();

class _AlwaysOnline implements DeviceNetwork {
  @override
  bool get online => true;

  @override
  Stream<bool> get changes => const Stream<bool>.empty();

  @override
  void dispose() {}
}
