import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'connection_checker.dart';
import 'device_network_base.dart';
import 'device_network_stub.dart'
    if (dart.library.js_interop) 'device_network_web.dart'
    as platform;
import 'server_reachability.dart';

export 'device_network_base.dart';

/// The network of the device: the real one of the browser on the web, a device that is always online
/// everywhere else. A test gives a fake one.
final deviceNetworkProvider = Provider<DeviceNetwork>((ref) {
  final network = platform.makeDeviceNetwork();
  ref.onDispose(network.dispose);
  return network;
});

/// Tells [ServerReachability] what the network of the device does (bonus VI.4): while the device has
/// no network the app is offline, even if the server is on the same computer and still answers (the
/// calls of the app then fail at once, see `DeviceOfflineGuard`), and when the network is back the app
/// asks the server at once whether it is there.
///
/// The strip at the edge of the app starts it ([deviceWatcherProvider]), so it only works when the
/// app announces the connection.
class DeviceWatcher {
  DeviceWatcher(this._ref) {
    final network = _ref.read(deviceNetworkProvider);
    _subscription = network.changes.listen((online) => refresh(online: online));
    _ref.onDispose(() => unawaited(_subscription.cancel()));
  }

  final Ref _ref;
  late final StreamSubscription<bool> _subscription;

  /// Reads the network of the device again (the app starts, it comes back to the screen, or the user
  /// asks to try again), or takes the news that the device just gave ([online]).
  void refresh({bool? online}) {
    if (!_ref.mounted) return;
    final reachability = _ref.read(serverReachabilityProvider.notifier);
    final now = online ?? _ref.read(deviceNetworkProvider).online;
    final was = _ref.read(serverReachabilityProvider).deviceOnline;
    reachability.setDeviceOnline(now);
    // The network is back: the server may be there, and the app finds out now, not at the next call.
    if (now && !was) unawaited(_ref.read(connectionCheckerProvider).check());
  }
}

/// The watcher of the device, started when it is first read.
final deviceWatcherProvider = Provider<DeviceWatcher>((ref) {
  final watcher = DeviceWatcher(ref);
  // The first look at the network comes right after this provider is built: while a provider is
  // being built it may not change another one (a browser that starts offline would break that).
  scheduleMicrotask(watcher.refresh);
  return watcher;
});
