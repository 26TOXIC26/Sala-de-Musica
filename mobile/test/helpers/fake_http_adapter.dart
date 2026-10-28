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
  ///
  /// The body is JSON, like the real backend. For a crash of Django, give the
  /// HTML page and `'text/html'` as [contentType]: with a JSON content type and
  /// an HTML body, Dio cannot read the answer.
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

  /// Nothing answers: the server is off.
  factory FakeHttpAdapter.down() {
    return FakeHttpAdapter((options) async {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'The server is off (a fake, for the test).',
      );
    });
  }

  /// The server answers the check of the login at the start (the first
  /// `GET auth/me/`), then it is off. This is the default of `pumpApp`: a test
  /// with a saved login opens its page (and does not land on the page *Can't
  /// reach the server*), and every other call fails like with [down].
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
