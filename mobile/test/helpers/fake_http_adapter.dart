import 'dart:typed_data';

import 'package:dio/dio.dart';

/// A fake "network" for tests. It never uses the real network.
///
/// Dio hands every request to an adapter. In the app the adapter talks to the
/// network. In a test we give this fake one, which answers as we decide and
/// remembers every request (so a test can look at the address and the headers).
class FakeHttpAdapter implements HttpClientAdapter {
  FakeHttpAdapter(this._answer);

  /// The backend answers with this status (200, 401, 500...).
  factory FakeHttpAdapter.answers(int statusCode, [String body = '{}']) {
    return FakeHttpAdapter((options) async {
      return ResponseBody.fromString(
        body,
        statusCode,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });
  }

  /// Nothing answers: the server is off.
  factory FakeHttpAdapter.down() {
    return FakeHttpAdapter((options) async {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'The server is off (a fake, for the test).',
      );
    });
  }

  final Future<ResponseBody> Function(RequestOptions options) _answer;

  /// Every request that arrived, in order.
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    return _answer(options);
  }

  @override
  void close({bool force = false}) {}
}
