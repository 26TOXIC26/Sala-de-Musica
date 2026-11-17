import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'device_network_base.dart';

/// The network of a browser: `navigator.onLine`, and the events *online* and *offline* that the
/// browser sends when the network of the computer comes or goes (the WiFi is turned off, the cable
/// is pulled). It also says *offline* for the *Offline* choice of the developer tools.
DeviceNetwork makeDeviceNetwork() => _BrowserNetwork();

class _BrowserNetwork implements DeviceNetwork {
  _BrowserNetwork() {
    web.window.addEventListener('online', _onOnline);
    web.window.addEventListener('offline', _onOffline);
  }

  final StreamController<bool> _changes = StreamController<bool>.broadcast();

  late final JSFunction _onOnline = ((web.Event _) => _changes.add(true)).toJS;
  late final JSFunction _onOffline = ((web.Event _) => _changes.add(
    false,
  )).toJS;

  @override
  bool get online => web.window.navigator.onLine;

  @override
  Stream<bool> get changes => _changes.stream;

  @override
  void dispose() {
    web.window.removeEventListener('online', _onOnline);
    web.window.removeEventListener('offline', _onOffline);
    unawaited(_changes.close());
  }
}
