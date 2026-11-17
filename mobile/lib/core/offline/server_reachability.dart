import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_exception.dart';
import '../clock/clock.dart';

/// Can the phone reach the backend right now? (bonus VI.4, *Offline Mode*)
class Reachability {
  const Reachability({required this.online, this.offlineSince});

  /// `true`: the last call got an answer (any answer, even a 401 or a 500: a server that
  /// answers is a server that is there).
  final bool online;

  /// The moment of the first call that got no answer. `null` while [online].
  final DateTime? offlineSince;

  bool get offline => !online;
}

/// What the app knows about the network, learned **from its own calls**: a call that gets no
/// answer (no network, a server that is off, a timeout) puts the app *offline*, and the next
/// call that gets an answer puts it back *online*. No plugin is needed, and the app cannot
/// disagree with its own calls (a phone can show full bars and still not reach the server).
///
/// It only changes when the answer to *can I reach the server?* changes, so a page that
/// watches it is not drawn for every call.
class ServerReachability extends Notifier<Reachability> {
  @override
  Reachability build() => const Reachability(online: true);

  /// A call got an answer from the server.
  void reportAnswer() {
    if (!ref.mounted || state.online) return;
    state = const Reachability(online: true);
  }

  /// A call got no answer.
  void reportNoAnswer() {
    if (!ref.mounted || state.offline) return;
    state = Reachability(
      online: false,
      offlineSince: ref.read(clockProvider)(),
    );
  }
}

/// Is the app online? The first call that fails puts it offline (see [ServerReachability]).
final serverReachabilityProvider =
    NotifierProvider<ServerReachability, Reachability>(ServerReachability.new);

/// Tells [ServerReachability] about every call of the Dio client of the app. It never changes a
/// call: it only looks at how it ended.
class ReachabilityInterceptor extends Interceptor {
  ReachabilityInterceptor({required this.onAnswer, required this.onNoAnswer});

  /// The server answered.
  final void Function() onAnswer;

  /// The server did not answer.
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
    if (err.type != DioExceptionType.cancel) {
      final kind = ApiException.fromDioException(err).kind;
      if (kind == ApiErrorKind.noNetwork || kind == ApiErrorKind.timeout) {
        onNoAnswer();
      } else {
        onAnswer();
      }
    }
    handler.next(err);
  }
}
