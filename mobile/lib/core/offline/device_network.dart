import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'connection_checker.dart';
import 'device_network_base.dart';
import 'device_network_stub.dart'
    if (dart.library.js_interop) 'device_network_web.dart'
    as platform;
import 'server_reachability.dart';

export 'device_network_base.dart';

final deviceNetworkProvider = Provider<DeviceNetwork>((ref) {
  final network = platform.makeDeviceNetwork();
  ref.onDispose(network.dispose);
  return network;
});

class DeviceWatcher {
  DeviceWatcher(this._ref) {
    final network = _ref.read(deviceNetworkProvider);
    _subscription = network.changes.listen((online) => refresh(online: online));
    _ref.onDispose(() => unawaited(_subscription.cancel()));
  }

  final Ref _ref;
  late final StreamSubscription<bool> _subscription;

  void refresh({bool? online}) {
    if (!_ref.mounted) return;
    final reachability = _ref.read(serverReachabilityProvider.notifier);
    final now = online ?? _ref.read(deviceNetworkProvider).online;
    final was = _ref.read(serverReachabilityProvider).deviceOnline;
    reachability.setDeviceOnline(now);
    if (now && !was) unawaited(_ref.read(connectionCheckerProvider).check());
  }
}

final deviceWatcherProvider = Provider<DeviceWatcher>((ref) {
  final watcher = DeviceWatcher(ref);
  scheduleMicrotask(watcher.refresh);
  return watcher;
});
