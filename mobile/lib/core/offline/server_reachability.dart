import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../clock/clock.dart';

class Reachability {
  const Reachability({
    required this.serverUp,
    this.deviceOnline = true,
    this.offlineSince,
  });

  final bool serverUp;

  final bool deviceOnline;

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

class ServerReachability extends Notifier<Reachability> {
  @override
  Reachability build() => const Reachability(serverUp: true);

  void reportAnswer() {
    if (!ref.mounted || state.serverUp) return;
    _change(serverUp: true);
  }

  void reportNoAnswer() {
    if (!ref.mounted || !state.serverUp) return;
    _change(serverUp: false);
  }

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
      offlineSince: online
          ? null
          : (was.online ? ref.read(clockProvider)() : was.offlineSince),
    );
  }
}

final announceConnectionProvider = Provider<bool>((ref) => true);

final serverReachabilityProvider =
    NotifierProvider<ServerReachability, Reachability>(ServerReachability.new);

class ReachabilityInterceptor extends Interceptor {
  ReachabilityInterceptor({required this.onAnswer, required this.onNoAnswer});

  final void Function() onAnswer;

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
        break;
      default:
        if (err.response != null) onAnswer();
    }
    handler.next(err);
  }
}

class DeviceOfflineGuard extends Interceptor {
  DeviceOfflineGuard({required this.isOffline});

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
