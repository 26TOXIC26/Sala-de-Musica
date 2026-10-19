import 'package:app/core/api/api_client.dart';
import 'package:app/core/api/connection_check.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_http_adapter.dart';
import '../../helpers/pump_app.dart';

/// Asks "is the backend there?" with a fake network.
Future<ConnectionStatus> _check(FakeHttpAdapter adapter) {
  final dio = createDio(
    serverAddress: 'http://localhost:8000',
    clientInfo: fakeClientInfo,
    adapter: adapter,
  );
  return checkConnection(dio);
}

void main() {
  test('any answer from the backend means connected, even 401', () async {
    // 401 is what the backend says when we are not logged in. It is an answer.
    for (final status in [200, 204, 301, 400, 401, 403, 404, 500, 502, 503]) {
      expect(
        await _check(FakeHttpAdapter.answers(status)),
        ConnectionStatus.connected,
        reason: 'status $status',
      );
    }
  });

  test('an answer that is not JSON still means connected', () async {
    // For example an error page of a proxy.
    final adapter = FakeHttpAdapter.answers(502, '<html>Bad gateway</html>');

    expect(await _check(adapter), ConnectionStatus.connected);
  });

  test('no answer at all means unreachable', () async {
    expect(await _check(FakeHttpAdapter.down()), ConnectionStatus.unreachable);
  });

  test('a server that is too slow means unreachable', () async {
    for (final type in [
      DioExceptionType.connectionTimeout,
      DioExceptionType.receiveTimeout,
      DioExceptionType.sendTimeout,
      DioExceptionType.connectionError,
      DioExceptionType.unknown,
    ]) {
      final adapter = FakeHttpAdapter((options) async {
        throw DioException(requestOptions: options, type: type);
      });

      expect(
        await _check(adapter),
        ConnectionStatus.unreachable,
        reason: '$type',
      );
    }
  });

  test('it asks GET auth/me/ (the backend says 401 without a token)', () async {
    final adapter = FakeHttpAdapter.answers(401);

    await _check(adapter);

    final request = adapter.requests.single;
    expect(request.method, 'GET');
    expect(request.uri.toString(), 'http://localhost:8000/api/auth/me/');
  });

  test(
    'the question also carries the 3 headers (so the backend logs it)',
    () async {
      final adapter = FakeHttpAdapter.answers(401);

      await _check(adapter);

      final headers = adapter.requests.single.headers;
      expect(headers['X-Client-Platform'], 'Android');
      expect(headers['X-Device-Model'], 'Pixel 8');
      expect(headers['X-App-Version'], '0.1.0');
    },
  );
}
