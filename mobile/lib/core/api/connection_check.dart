import 'package:dio/dio.dart';

/// The answer to the question "can the app reach the backend?".
enum ConnectionStatus {
  /// The backend answered.
  connected,

  /// Nothing answered: the server is off, the address is wrong, there is no
  /// network, or it was too slow.
  unreachable,
}

/// Asks the backend one small question (`GET auth/me/`) and says if it answered.
///
/// **Any** answer means "connected", even `401` ("who are you?", because we
/// did not log in) or an error page. We only want to know that the server is
/// there. Only "no answer at all" means "unreachable".
Future<ConnectionStatus> checkConnection(Dio dio) async {
  try {
    await dio.get<String>(
      'auth/me/',
      options: Options(
        // By default Dio treats 401, 404 or 500 as errors. Here they are
        // answers, so they are good news.
        validateStatus: (_) => true,
        // We do not read the answer, so there is nothing to decode.
        responseType: ResponseType.plain,
        receiveTimeout: const Duration(seconds: 5),
      ),
    );
    return ConnectionStatus.connected;
  } on DioException {
    // The server is off, a wrong address, no network, too slow...
    return ConnectionStatus.unreachable;
  }
}
