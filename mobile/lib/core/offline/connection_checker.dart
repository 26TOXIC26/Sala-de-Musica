import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import '../config/server_address_provider.dart';
import 'server_reachability.dart';

class ConnectionChecker {
  ConnectionChecker(this._ref);

  final Ref _ref;

  Future<bool>? _asking;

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

  Future<bool> check() => _asking ??= _ask().whenComplete(() => _asking = null);

  Future<bool> _ask() async {
    final dio = _ref.read(dioFactoryProvider)(_ref.read(serverAddressProvider));
    var answered = false;
    try {
      await dio.get<Object?>(
        'health/',
        options: Options(
          validateStatus: (_) => true,
          responseType: ResponseType.plain,
          receiveTimeout: const Duration(seconds: 5),
        ),
      );
      answered = true;
    } on DioException catch (_) {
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

final connectionCheckerProvider = Provider<ConnectionChecker>(
  ConnectionChecker.new,
);
