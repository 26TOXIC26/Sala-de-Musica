import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../clock/clock.dart';

/// Can the app reach the backend right now? (bonus VI.4, *Offline Mode*)
///
/// The app is **online** when two things are true: the device has a network ([deviceOnline]: the
/// WiFi or the mobile data is on, the phone is not in airplane mode; the browser says it) and the
/// server answers ([serverUp]).
class Reachability {
  const Reachability({
    required this.serverUp,
    this.deviceOnline = true,
    this.offlineSince,
  });

  /// `true`: the server answers (any answer, even a 401 or a 500: a server that answers is a server
  /// that is there).
  final bool serverUp;

  /// `true`: the device has a network. A backend on the same computer as the app (a developer) still
  /// answers when the WiFi is off, but the app is offline all the same: that is what the user sees.
  final bool deviceOnline;

  /// The moment when the app went offline. `null` while [online].
  final DateTime? offlineSince;

  bool get online => serverUp && deviceOnline;

  bool get offline => !online;

  @override
  bool operator ==(Object other) =>
      other is Reachability &&
      other.serverUp == serverUp &&
      other.deviceOnline == deviceOnline &&
      other.offlineSince == offlineSince;

  @override
  int get hashCode => Object.hash(serverUp, deviceOnline, offlineSince);
}

/// What the app knows about the connection. It is told by `ConnectionChecker` (a call that failed, a
/// socket that closed: *is the server really away?*), by the live connection, by every call that gets
/// an answer, and by the device (`DeviceWatcher`).
///
/// It only changes when something it knows changes, so a page that watches it is not drawn for every
/// call.
class ServerReachability extends Notifier<Reachability> {
  @override
  Reachability build() => const Reachability(serverUp: true);

  /// The server answered something: it is there.
  void reportAnswer() {
    if (!ref.mounted || state.serverUp) return;
    _change(serverUp: true);
  }

  /// The server did not answer (and it was checked: see `ConnectionChecker`).
  void reportNoAnswer() {
    if (!ref.mounted || !state.serverUp) return;
    _change(serverUp: false);
  }

  /// The device has a network ([online] `true`) or has none: the WiFi was turned off, the phone went
  /// in airplane mode, the browser says *offline*.
  void setDeviceOnline(bool online) {
    if (!ref.mounted || state.deviceOnline == online) return;
    _change(deviceOnline: online);
  }

  void _change({bool? serverUp, bool? deviceOnline}) {
    final was = state;
    final up = serverUp ?? was.serverUp;
    final device = deviceOnline ?? was.deviceOnline;
    final online = up && device;
    state = Reachability(
      serverUp: up,
      deviceOnline: device,
      // The time of the first moment offline: it does not move while the app stays offline.
      offlineSince: online
          ? null
          : (was.online ? ref.read(clockProvider)() : was.offlineSince),
    );
  }
}

/// Does the app **announce** a lost connection (the red strip *You're offline* at the edge of the app,
/// then the green one *Back online*), keep a live connection to the server, ask before it believes
/// that the server is gone, and follow the network of the device? It does (`true`). A test turns it
/// off (`pumpApp` does): a call that fails in a test is then reported at once, as it was before the
/// strip, and starts no timer, so the pages of the tests are not pushed by a strip that the test did
/// not ask for.
final announceConnectionProvider = Provider<bool>((ref) => true);

/// Is the app online? (see [ServerReachability])
final serverReachabilityProvider =
    NotifierProvider<ServerReachability, Reachability>(ServerReachability.new);

/// Tells what happened to every call of the Dio client of the app. It never changes a call: it only
/// looks at how it ended.
///
/// - The server **answered** (any status, 404 and 500 too): [onAnswer]. It is there.
/// - The call **could not reach** the server (no network, nobody listening at that address, a
///   connection that did not open in time): [onNoAnswer]. It is only a **doubt**: the app asks the
///   server before it says that it is gone (a call can fail alone: a browser that refuses one
///   request, a server that restarts).
/// - A call that **reached** the server and waited too long for the answer (the sending or the
///   receiving timed out) says nothing: the server is there, only slow (a search that goes to
///   another service), and the call has its own message.
class ReachabilityInterceptor extends Interceptor {
  ReachabilityInterceptor({required this.onAnswer, required this.onNoAnswer});

  /// The server answered.
  final void Function() onAnswer;

  /// The call could not reach the server.
  final void Function() onNoAnswer;

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    onAnswer();
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    switch (err.type) {
      case DioExceptionType.connectionError:
      case DioExceptionType.connectionTimeout:
        onNoAnswer();
      case DioExceptionType.badResponse:
        onAnswer();
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.cancel:
        // Connected but slow, or the app itself gave up: nothing to learn.
        break;
      default:
        // The server answered (even if Dio could not read the answer): it is there.
        if (err.response != null) onAnswer();
    }
    handler.next(err);
  }
}

/// Stops the calls of the app while the device has no network: they fail at once with the error of a
/// call that could not reach the server, as if the network were really gone.
///
/// Without it, an app whose backend is on the same computer (a developer, an evaluator on a laptop)
/// would go on talking to it with the WiFi off, and the strip would say *offline* while every song
/// that the user adds goes through. With it, the strip and the app agree: nothing is sent, the saved
/// copy is read, the changes wait on the phone and go out when the network is back.
class DeviceOfflineGuard extends Interceptor {
  DeviceOfflineGuard({required this.isOffline});

  /// Does the device have no network now?
  final bool Function() isOffline;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (isOffline()) {
      handler.reject(
        DioException.connectionError(
          requestOptions: options,
          reason: 'The device has no network.',
        ),
        true,
      );
      return;
    }
    handler.next(options);
  }
}
