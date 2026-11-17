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

/// Does the app **announce** a lost connection (the red strip *You're offline* at the top, then the
/// green one *Back online*) and keep asking the server whether it is back, whatever the user has
/// on the phone? It does (`true`). A test turns it off (`pumpApp` does): a call that fails in a
/// test is then no news for the screen and starts no timer, so the pages of the tests are not
/// pushed down by a strip that the test did not ask for.
final announceConnectionProvider = Provider<bool>((ref) => true);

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
