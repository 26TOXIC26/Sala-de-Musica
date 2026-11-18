import 'dart:typed_data';

import 'package:dio/dio.dart';

class FakeHttpAdapter implements HttpClientAdapter {
  FakeHttpAdapter(this._answer);

  factory FakeHttpAdapter.answers(
    int statusCode, [
    String body = '{}',
    String contentType = Headers.jsonContentType,
  ]) {
    return FakeHttpAdapter((options) async {
      return ResponseBody.fromString(
        body,
        statusCode,
        headers: {
          Headers.contentTypeHeader: [contentType],
        },
      );
    });
  }

  factory FakeHttpAdapter.down() {
    return FakeHttpAdapter((options) async {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'The server is off (a fake, for the test).',
      );
    });
  }

  factory FakeHttpAdapter.downAfterStart() {
    var checked = false;
    return FakeHttpAdapter((options) async {
      if (!checked && options.method == 'GET' && options.path == 'auth/me/') {
        checked = true;
        return ResponseBody.fromString(
          '{}',
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      }
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'The server is off (a fake, for the test).',
      );
    });
  }

  final Future<ResponseBody> Function(RequestOptions options) _answer;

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
