import 'package:dio/dio.dart';

enum ConnectionStatus { connected, unreachable }

Future<ConnectionStatus> checkConnection(Dio dio) async {
  try {
    await dio.get<String>(
      'auth/me/',
      options: Options(
        validateStatus: (_) => true,
        responseType: ResponseType.plain,
        receiveTimeout: const Duration(seconds: 5),
      ),
    );
    return ConnectionStatus.connected;
  } on DioException {
    return ConnectionStatus.unreachable;
  }
}
