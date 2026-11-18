import 'dart:async';

import 'device_network_base.dart';

DeviceNetwork makeDeviceNetwork() => _AlwaysOnline();

class _AlwaysOnline implements DeviceNetwork {
  @override
  bool get online => true;

  @override
  Stream<bool> get changes => const Stream<bool>.empty();

  @override
  void dispose() {}
}
