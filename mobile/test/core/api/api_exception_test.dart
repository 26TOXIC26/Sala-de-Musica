import 'package:app/core/api/api_exception.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_http_adapter.dart';

// The bodies in these tests are copied from the REAL backend (we asked it with
// `curl` on 2026-10-20), so the tests use the shapes that it really sends.

/// Shorthand: the problem for an answer with [status] and [body].
ApiException answer(int status, Object? body) {
  return ApiException.fromResponse(statusCode: status, body: body);
}

final _requestOptions = RequestOptions(path: 'auth/me/');

void main() {
  group('{"error": "..."}', () {
    test('a wrong login (401) keeps the sentence of the server', () {
      final problem = answer(401, {'error': 'Invalid email or password.'});

      expect(problem.kind, ApiErrorKind.unauthorized);
      expect(problem.statusCode, 401);
      expect(problem.message, 'Invalid email or password.');
      expect(problem.fieldErrors, isEmpty);
    });

    test('403 keeps the sentence of the server', () {
      final problem = answer(403, {
        'error': 'Only the playlist creator can invite members.',
      });

      expect(problem.kind, ApiErrorKind.forbidden);
      expect(problem.message, 'Only the playlist creator can invite members.');
    });

    test('400 with an error is not a field problem', () {
      final problem = answer(400, {'error': 'Token is required.'});

      expect(problem.kind, ApiErrorKind.invalid);
      expect(problem.message, 'Token is required.');
      expect(problem.fieldErrors, isEmpty);
    });

    test('403 with needs_verification is its own kind, with our sentence', () {
      // What the real backend sends for a login with an email that is not
      // verified (we asked it, 2026-10-21).
      final problem = answer(403, {
        'error': 'Email is not verified. Please check your inbox (Mailhog).',
        'needs_verification': true,
      });

      expect(problem.kind, ApiErrorKind.emailNotVerified);
      expect(problem.statusCode, 403);
      // The sentence of the server talks about Mailhog: not for a user.
      expect(
        problem.message,
        'Your email is not verified yet. Check your inbox.',
      );
      expect(problem.fieldErrors, isEmpty);
    });

    test('403 with needs_verification also carries the secret to wait for the '
        'link, and it is not written in a log', () {
      // What the real backend sends since gap G27 (2026-10-29): only after the right
      // password.
      final problem = answer(403, {
        'error': 'Email is not verified. Please check your inbox (Mailhog).',
        'needs_verification': true,
        'wait_token': 'secret-of-this-phone',
      });

      expect(problem.kind, ApiErrorKind.emailNotVerified);
      expect(problem.waitToken, 'secret-of-this-phone');
      expect(problem.toString(), isNot(contains('secret-of-this-phone')));
      // An older backend gives none, and an odd value is none.
      expect(
        answer(403, {'error': 'x', 'needs_verification': true}).waitToken,
        isNull,
      );
      expect(
        answer(403, {
          'error': 'x',
          'needs_verification': true,
          'wait_token': '',
        }).waitToken,
        isNull,
      );
    });

    test('a secret is only read from the answer *email not verified*', () {
      expect(answer(401, {'wait_token': 'secret'}).waitToken, isNull);
      expect(answer(400, {'wait_token': 'secret'}).waitToken, isNull);
      expect(
        answer(403, {'error': 'No.', 'wait_token': 'secret'}).waitToken,
        isNull,
      );
      expect(
        answer(403, {
          'needs_verification': false,
          'wait_token': 'secret',
        }).waitToken,
        isNull,
      );
    });

    test('needs_verification must be true and the status must be 403', () {
      expect(
        answer(403, {'error': 'No.', 'needs_verification': false}).kind,
        ApiErrorKind.forbidden,
      );
      expect(
        answer(403, {'error': 'No.', 'needs_verification': 'yes'}).kind,
        ApiErrorKind.forbidden,
      );
      expect(
        answer(400, {'error': 'No.', 'needs_verification': true}).kind,
        ApiErrorKind.invalid,
      );
      expect(
        answer(403, {'error': 'Only the creator.'}).message,
        'Only the creator.',
      );
    });

    test('409 (playlist order) ignores the extra keys of the body', () {
      final problem = answer(409, {
        'error': 'The playlist changed. Reload it.',
        'conflict': true,
        'current_server_version': 3,
      });

      expect(problem.kind, ApiErrorKind.conflict);
      expect(problem.message, 'The playlist changed. Reload it.');
      expect(problem.fieldErrors, isEmpty);
    });
  });

  group('{"detail": "..."}', () {
    test('401 without a token says our own sentence', () {
      final problem = answer(401, {
        'detail': 'Authentication credentials were not provided.',
      });

      expect(problem.kind, ApiErrorKind.unauthorized);
      expect(problem.message, 'Please log in again.');
    });

    test('401 with a bad token (the long body of the JWT library)', () {
      final problem = answer(401, {
        'detail': 'Given token not valid for any token type',
        'code': 'token_not_valid',
        'messages': [
          {
            'token_class': 'AccessToken',
            'token_type': 'access',
            'message': 'Token is invalid',
          },
        ],
      });

      expect(problem.kind, ApiErrorKind.unauthorized);
      expect(problem.message, 'Please log in again.');
    });

    test('403 keeps the detail', () {
      final problem = answer(403, {
        'detail': 'You do not have permission to perform this action.',
      });

      expect(problem.kind, ApiErrorKind.forbidden);
      expect(
        problem.message,
        'You do not have permission to perform this action.',
      );
    });

    test('404 says "Not found." and hides the technical detail', () {
      final problem = answer(404, {
        'detail': 'No Playlist matches the given query.',
      });

      expect(problem.kind, ApiErrorKind.notFound);
      expect(problem.message, 'Not found.');
    });

    test('429 (too many tries) says our own sentence and hides the detail', () {
      // The real answer of the backend (we asked it with `curl` on 2026-10-22).
      final problem = answer(429, {
        'detail': 'Request was throttled. Expected available in 60 seconds.',
      });

      expect(problem.kind, ApiErrorKind.tooManyRequests);
      expect(problem.statusCode, 429);
      expect(problem.message, 'Too many tries. Wait a minute.');
      expect(problem.fieldErrors, isEmpty);
    });

    test('405 is "unknown" but keeps the detail and the status', () {
      final problem = answer(405, {'detail': 'Method "DELETE" not allowed.'});

      expect(problem.kind, ApiErrorKind.unknown);
      expect(problem.statusCode, 405);
      expect(problem.message, 'Method "DELETE" not allowed.');
    });

    test('400 with a detail keeps it', () {
      final problem = answer(400, {'detail': 'JSON parse error - bad body'});

      expect(problem.kind, ApiErrorKind.invalid);
      expect(problem.message, 'JSON parse error - bad body');
    });
  });

  group('{"field": ["message"]}', () {
    test('the register form: one problem for each field', () {
      final problem = answer(400, {
        'email': ['Enter a valid email address.'],
        'password': ['Ensure this field has at least 8 characters.'],
        'display_name': ['This field is required.'],
      });

      expect(problem.kind, ApiErrorKind.invalid);
      expect(problem.fieldErrors, {
        'email': 'Enter a valid email address.',
        'password': 'Ensure this field has at least 8 characters.',
        'display_name': 'This field is required.',
      });
      // The main message is the first problem.
      expect(problem.message, 'Enter a valid email address.');
    });

    test('only the first problem of a field is kept', () {
      final problem = answer(400, {
        'email': ['First.', 'Second.'],
      });

      expect(problem.fieldErrors, {'email': 'First.'});
    });

    test('a field with no message is left out', () {
      final problem = answer(400, {
        'email': <String>[],
        'title': ['This field is required.'],
      });

      expect(problem.fieldErrors, {'title': 'This field is required.'});
    });

    test('non_field_errors is a key like the others', () {
      final problem = answer(400, {
        'non_field_errors': ['Unable to do this.'],
      });

      expect(problem.fieldErrors, {'non_field_errors': 'Unable to do this.'});
      expect(problem.message, 'Unable to do this.');
    });

    test('a field inside a field gives its first sentence', () {
      final problem = answer(400, {
        'profile': {
          'bio': ['Too long.'],
        },
      });

      expect(problem.fieldErrors, {'profile': 'Too long.'});
    });

    test('422 is the same as 400', () {
      final problem = answer(422, {
        'title': ['This field is required.'],
      });

      expect(problem.kind, ApiErrorKind.invalid);
      expect(problem.fieldErrors, {'title': 'This field is required.'});
    });
  });

  group('other bodies', () {
    test('a list of sentences', () {
      final problem = answer(400, ['You cannot send a request to yourself.']);

      expect(problem.kind, ApiErrorKind.invalid);
      expect(problem.message, 'You cannot send a request to yourself.');
      expect(problem.fieldErrors, isEmpty);
    });

    test('a web page for an unknown address (404)', () {
      final problem = answer(404, '<!DOCTYPE html><html>Page not found</html>');

      expect(problem.kind, ApiErrorKind.notFound);
      expect(problem.message, 'Not found.');
    });

    test('a crash page (500) never shows what the server wrote', () {
      for (final body in [
        '<!DOCTYPE html><html>Server error</html>',
        {'detail': 'boom'},
        {'error': 'boom'},
      ]) {
        final problem = answer(500, body);

        expect(problem.kind, ApiErrorKind.server);
        expect(
          problem.message,
          'The server has a problem. Try again in a moment.',
        );
      }
    });

    test('a 429 never shows what the server wrote', () {
      for (final body in [
        null,
        '',
        '<!DOCTYPE html><html>Too Many Requests</html>',
        {'error': 'Slow down, please.'},
        {'detail': 'Request was throttled.'},
        {
          'email': ['Try later.'],
        },
        ['Try later.'],
      ]) {
        final problem = answer(429, body);

        expect(problem.kind, ApiErrorKind.tooManyRequests, reason: '$body');
        expect(problem.message, 'Too many tries. Wait a minute.');
        expect(problem.fieldErrors, isEmpty);
      }
    });

    test('502 and 503 are server problems too', () {
      expect(answer(502, null).kind, ApiErrorKind.server);
      expect(answer(503, '').kind, ApiErrorKind.server);
    });

    test('a body that is JSON text is decoded (a call for plain text)', () {
      final problem = answer(401, '{"error":"Invalid email or password."}');

      expect(problem.message, 'Invalid email or password.');
    });

    test('a broken JSON text gives the default sentence', () {
      final problem = answer(400, '{oops');

      expect(problem.kind, ApiErrorKind.invalid);
      expect(problem.message, 'Please check what you wrote and try again.');
    });

    test('the message is never empty, whatever the body', () {
      final bodies = <Object?>[
        null,
        '',
        '   ',
        <String, Object?>{},
        <Object?>[],
        {'unknown_key': 1},
        {'conflict': true},
        {'error': ''},
        {'error': '   ', 'detail': ''},
        {'email': <String>[]},
        42,
      ];
      for (final status in [400, 401, 403, 404, 409, 418, 429, 500]) {
        for (final body in bodies) {
          final problem = answer(status, body);

          expect(
            problem.message.trim(),
            isNotEmpty,
            reason: 'status $status, body $body',
          );
        }
      }
    });

    test('no status code at all is "unknown"', () {
      final problem = ApiException.fromResponse();

      expect(problem.kind, ApiErrorKind.unknown);
      expect(problem.statusCode, isNull);
      expect(problem.message, 'Something went wrong. Try again.');
    });
  });

  group('no answer, or too slow', () {
    test('every time-out is "timeout"', () {
      final errors = [
        DioException.connectionTimeout(
          timeout: const Duration(seconds: 5),
          requestOptions: _requestOptions,
        ),
        DioException.sendTimeout(
          timeout: const Duration(seconds: 5),
          requestOptions: _requestOptions,
        ),
        DioException.receiveTimeout(
          timeout: const Duration(seconds: 10),
          requestOptions: _requestOptions,
        ),
        DioException.transformTimeout(
          timeout: const Duration(seconds: 10),
          requestOptions: _requestOptions,
        ),
      ];
      for (final error in errors) {
        final problem = ApiException.fromDioException(error);

        expect(problem.kind, ApiErrorKind.timeout, reason: '${error.type}');
        expect(problem.statusCode, isNull);
        expect(problem.message, 'The server is too slow to answer. Try again.');
      }
    });

    test('a connection error is "noNetwork"', () {
      final problem = ApiException.fromDioException(
        DioException.connectionError(
          requestOptions: _requestOptions,
          reason: 'The server is off.',
        ),
      );

      expect(problem.kind, ApiErrorKind.noNetwork);
      expect(problem.statusCode, isNull);
      expect(problem.message, contains("Can't reach the server"));
    });

    test('a bad certificate and a cancelled request are "unknown"', () {
      final certificate = ApiException.fromDioException(
        DioException.badCertificate(requestOptions: _requestOptions),
      );
      final cancelled = ApiException.fromDioException(
        DioException.requestCancelled(
          requestOptions: _requestOptions,
          reason: 'stop',
        ),
      );

      expect(certificate.kind, ApiErrorKind.unknown);
      expect(certificate.message, contains('certificate'));
      expect(cancelled.kind, ApiErrorKind.unknown);
      expect(cancelled.message, 'The request was cancelled.');
    });

    test('an unknown Dio error without an answer is "unknown"', () {
      final problem = ApiException.fromDioException(
        DioException(requestOptions: _requestOptions),
      );

      expect(problem.kind, ApiErrorKind.unknown);
      expect(problem.message, 'Something went wrong. Try again.');
    });

    test('an unknown Dio error WITH an answer still uses the status code', () {
      // For example the server says 502 with a body that Dio cannot read.
      final problem = ApiException.fromDioException(
        DioException(
          requestOptions: _requestOptions,
          response: Response(requestOptions: _requestOptions, statusCode: 502),
        ),
      );

      expect(problem.kind, ApiErrorKind.server);
      expect(problem.statusCode, 502);
    });
  });

  group('ApiException.from', () {
    test('gives an ApiException back unchanged', () {
      const problem = ApiException(
        kind: ApiErrorKind.forbidden,
        message: 'No.',
      );

      expect(ApiException.from(problem), same(problem));
    });

    test('any other error is "unknown"', () {
      expect(
        ApiException.from(const FormatException('bad')).kind,
        ApiErrorKind.unknown,
      );
      expect(ApiException.from('oops').kind, ApiErrorKind.unknown);
    });

    test('toString says the kind, the status and the message', () {
      final problem = answer(403, {'error': 'Not yours.'});

      expect(problem.toString(), 'ApiException(forbidden, 403): Not yours.');
    });
  });

  group('the whole way, with a real Dio and a fake network', () {
    /// Makes the call, expects it to fail, and gives the problem.
    Future<ApiException> problemOf(
      HttpClientAdapter adapter,
      String path,
    ) async {
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8000/api/'))
        ..httpClientAdapter = adapter;
      try {
        await dio.post<Object?>(path);
      } catch (error) {
        return ApiException.from(error);
      }
      fail('The call should have failed.');
    }

    test('400 with fields', () async {
      final problem = await problemOf(
        FakeHttpAdapter.answers(
          400,
          '{"email":["Enter a valid email address."],'
          '"display_name":["This field is required."]}',
        ),
        'auth/register/',
      );

      expect(problem.kind, ApiErrorKind.invalid);
      expect(problem.fieldErrors, {
        'email': 'Enter a valid email address.',
        'display_name': 'This field is required.',
      });
    });

    test('401 with an error sentence', () async {
      final problem = await problemOf(
        FakeHttpAdapter.answers(401, '{"error":"Invalid email or password."}'),
        'auth/login/',
      );

      expect(problem.kind, ApiErrorKind.unauthorized);
      expect(problem.message, 'Invalid email or password.');
    });

    test('429 with the Retry-After header of the backend', () async {
      final adapter = FakeHttpAdapter((options) async {
        return ResponseBody.fromString(
          '{"detail":"Request was throttled. Expected available in 60 seconds."}',
          429,
          headers: {
            Headers.contentTypeHeader: ['application/json'],
            'retry-after': ['60'],
          },
        );
      });

      final problem = await problemOf(adapter, 'auth/login/');

      expect(problem.kind, ApiErrorKind.tooManyRequests);
      expect(problem.statusCode, 429);
      expect(problem.message, 'Too many tries. Wait a minute.');
    });

    test('a crash page (500)', () async {
      final adapter = FakeHttpAdapter((options) async {
        return ResponseBody.fromString(
          '<!DOCTYPE html><html>Server Error (500)</html>',
          500,
          headers: {
            Headers.contentTypeHeader: ['text/html; charset=utf-8'],
          },
        );
      });

      final problem = await problemOf(adapter, 'playlists/');

      expect(problem.kind, ApiErrorKind.server);
      expect(problem.statusCode, 500);
    });

    test('the server is off', () async {
      final problem = await problemOf(FakeHttpAdapter.down(), 'auth/me/');

      expect(problem.kind, ApiErrorKind.noNetwork);
    });
  });
}
