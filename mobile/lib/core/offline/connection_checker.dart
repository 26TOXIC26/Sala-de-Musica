import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import '../config/server_address_provider.dart';
import 'server_reachability.dart';

/// Decides whether the server is really out of reach (bonus VI.4, *Offline Mode*).
///
/// A call that fails, a socket that closes, a ping that gets no answer: each one is only a **doubt**.
/// A browser may refuse one request and not the next one, a server may restart, a tab in the
/// background may answer late, and a backend that does not know sockets (a proxy, an older version)
/// refuses the socket and answers every call. If every doubt turned the strip red, and every answer
/// turned it green, the strip would flash for no reason.
///
/// So a doubt ([suspect]) is checked with **one question**, `GET /api/health/` (any answer, even a
/// 404 from an older backend, means that the server is there; see `core/health.py`), and only a
/// question that gets **no answer** puts the app offline. The question is asked once at a time (a
/// storm of doubts shares one question) and it is not written in the log of the server.
///
/// The checker is also what looks again while the app is offline ([check]): the first answer is the
/// end of the red strip.
class ConnectionChecker {
  ConnectionChecker(this._ref);

  final Ref _ref;

  /// The question that is on its way, if there is one.
  Future<bool>? _asking;

  /// Something says that the server may be out of reach. Gives `true` when the server is there after
  /// all, and `false` when it is away (the app is then offline).
  ///
  /// - The device has no network: the app is offline already, and there is nothing to ask.
  /// - The app does not announce the connection (the tests): the doubt is believed at once, as it was
  ///   before the strip.
  Future<bool> suspect() {
    if (!_ref.read(serverReachabilityProvider).deviceOnline) {
      return Future<bool>.value(false);
    }
    if (!_ref.read(announceConnectionProvider)) {
      _ref.read(serverReachabilityProvider.notifier).reportNoAnswer();
      return Future<bool>.value(false);
    }
    return check();
  }

  /// Asks the server whether it is there, and tells the result. Gives `true` when it answered.
  Future<bool> check() => _asking ??= _ask().whenComplete(() => _asking = null);

  Future<bool> _ask() async {
    // A Dio of its own, without the interceptors of the app: its failure must not be a new doubt, and
    // it must work while the device is said to have no network (it is the way to know).
    final dio = _ref.read(dioFactoryProvider)(_ref.read(serverAddressProvider));
    var answered = false;
    try {
      await dio.get<Object?>(
        'health/',
        options: Options(
          // Any answer is an answer: a 404 (an older backend) says that the server is there.
          validateStatus: (_) => true,
          responseType: ResponseType.plain,
          receiveTimeout: const Duration(seconds: 5),
        ),
      );
      answered = true;
    } on DioException {
      // Nobody answered (no network, nobody at that address, too slow).
    } finally {
      dio.close(force: true);
    }
    if (_ref.mounted) {
      final reachability = _ref.read(serverReachabilityProvider.notifier);
      if (answered) {
        reachability.reportAnswer();
      } else {
        reachability.reportNoAnswer();
      }
    }
    return answered;
  }
}

/// The checker of the app.
final connectionCheckerProvider = Provider<ConnectionChecker>(
  ConnectionChecker.new,
);
