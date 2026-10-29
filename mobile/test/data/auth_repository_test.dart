import 'package:app/core/api/api_client.dart';
import 'package:app/core/api/api_exception.dart';
import 'package:app/data/auth_repository.dart';
import 'package:app/data/auth_session.dart';
import 'package:app/data/pending_verification.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_http_adapter.dart';
import '../helpers/pump_app.dart';

// What the real backend answers to `POST auth/register/` (checked in 1.7; the secret
// `wait_token` since 2026-10-29, gap G27).
const _created = '''
{
  "message": "Registration successful. A verification email has been sent.",
  "user": {
    "id": "a3b3a32a-a933-4ec2-bd2d-edc6acd61c68",
    "email": "Maya@studio.cc",
    "display_name": "Maya",
    "avatar_url": null,
    "is_email_verified": false
  },
  "wait_token": "secret-of-this-phone"
}
''';

// What the real backend answers to `POST auth/verification-status/` once the link of the
// email was opened (tried on 2026-10-29), and before.
const _verified = '''
{
  "verified": true,
  "message": "Email successfully verified.",
  "tokens": {"refresh": "refresh-token-1", "access": "access-token-1"},
  "user": {"id": "a3b3", "email": "maya@studio.cc", "display_name": "Maya",
           "avatar_url": null, "is_email_verified": true}
}
''';
const _notYet = '{"verified": false}';

/// An [AuthRepository] that talks to a fake network.
AuthRepository _repositoryWith(FakeHttpAdapter adapter) {
  final dio = createDio(
    serverAddress: 'http://localhost:8000',
    clientInfo: fakeClientInfo,
    adapter: adapter,
  );
  return AuthRepository(dio);
}

void main() {
  group('cleanEmail', () {
    test('no space around it, and all in lower case', () {
      expect(cleanEmail('  Maya@STUDIO.Cc  '), 'maya@studio.cc');
      expect(cleanEmail('alice@42.FR'), 'alice@42.fr');
      expect(cleanEmail('maya@studio.cc'), 'maya@studio.cc');
    });
  });

  group('register', () {
    test('sends the 3 values to POST auth/register/', () async {
      final adapter = FakeHttpAdapter.answers(201, _created);

      await _repositoryWith(adapter).register(
        email: 'maya@studio.cc',
        password: 'secret1234',
        displayName: 'Maya',
      );

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(
        request.uri.toString(),
        'http://localhost:8000/api/auth/register/',
      );
      // The names of the fields are the ones of the backend.
      expect(request.data, {
        'email': 'maya@studio.cc',
        'password': 'secret1234',
        'display_name': 'Maya',
      });
    });

    test('cuts the spaces and writes the email in lower case, but the '
        'password is sent as it was typed', () async {
      final adapter = FakeHttpAdapter.answers(201, _created);

      await _repositoryWith(adapter).register(
        email: '  Maya@STUDIO.cc ',
        password: ' secret 1234 ',
        displayName: '  Maya Lopez  ',
      );

      expect(adapter.requests.single.data, {
        'email': 'maya@studio.cc',
        'password': ' secret 1234 ',
        'display_name': 'Maya Lopez',
      });
    });

    test('gives back the email as the backend saved it, and the secret of '
        'this phone', () async {
      // The answer says `Maya@studio.cc`: that one is used, whatever we sent.
      final adapter = FakeHttpAdapter.answers(201, _created);

      final pending = await _repositoryWith(adapter).register(
        email: 'maya@studio.cc',
        password: 'secret1234',
        displayName: 'Maya',
      );

      expect(
        pending,
        const PendingVerification(
          email: 'Maya@studio.cc',
          waitToken: 'secret-of-this-phone',
        ),
      );
    });

    test('keeps the email that we sent when the answer has none, and has no '
        'secret', () async {
      for (final body in ['{}', '{"user": {}}', '{"user": 5}', '[]', '']) {
        final adapter = FakeHttpAdapter.answers(201, body);

        final pending = await _repositoryWith(adapter).register(
          email: ' Maya@Studio.cc ',
          password: 'secret1234',
          displayName: 'Maya',
        );

        expect(pending.email, 'maya@studio.cc', reason: 'answer: $body');
        expect(pending.waitToken, isNull, reason: 'answer: $body');
      }
    });

    test('an older backend gives no secret: the email is still kept', () async {
      // The answer of Register before gap G27: no `wait_token`.
      final adapter = FakeHttpAdapter.answers(
        201,
        '{"message": "ok", "user": {"email": "maya@studio.cc"}}',
      );

      final pending = await _repositoryWith(adapter).register(
        email: 'maya@studio.cc',
        password: 'secret1234',
        displayName: 'Maya',
      );

      expect(pending, const PendingVerification(email: 'maya@studio.cc'));
    });

    test('an empty or odd secret is no secret', () async {
      for (final secret in ['""', '5', 'null', '[]']) {
        final adapter = FakeHttpAdapter.answers(
          201,
          '{"user": {"email": "maya@studio.cc"}, "wait_token": $secret}',
        );

        final pending = await _repositoryWith(adapter).register(
          email: 'maya@studio.cc',
          password: 'secret1234',
          displayName: 'Maya',
        );

        expect(pending.waitToken, isNull, reason: 'secret: $secret');
      }
    });

    test(
      'a 400 throws an ApiException with the problem of each field',
      () async {
        // What the backend says when the email is already used.
        final adapter = FakeHttpAdapter.answers(
          400,
          '{"email": ["user with this email already exists."]}',
        );

        await expectLater(
          _repositoryWith(adapter).register(
            email: 'alice@42.fr',
            password: 'secret1234',
            displayName: 'Alice',
          ),
          throwsA(
            isA<ApiException>()
                .having((e) => e.kind, 'kind', ApiErrorKind.invalid)
                .having((e) => e.statusCode, 'statusCode', 400)
                .having((e) => e.fieldErrors, 'fieldErrors', {
                  'email': 'user with this email already exists.',
                }),
          ),
        );
      },
    );

    test('no server: the exception says so', () async {
      await expectLater(
        _repositoryWith(FakeHttpAdapter.down()).register(
          email: 'maya@studio.cc',
          password: 'secret1234',
          displayName: 'Maya',
        ),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.noNetwork,
          ),
        ),
      );
    });

    test('a crash of the server: the exception says so', () async {
      // Django shows an HTML page for a crash.
      final adapter = FakeHttpAdapter.answers(
        500,
        '<html>gaierror</html>',
        'text/html',
      );

      await expectLater(
        _repositoryWith(adapter).register(
          email: 'maya@studio.cc',
          password: 'secret1234',
          displayName: 'Maya',
        ),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.server,
          ),
        ),
      );
    });
  });

  group('checkVerification', () {
    test('sends the secret and gives back the login once the link was '
        'opened', () async {
      final adapter = FakeHttpAdapter.answers(200, _verified);

      final session = await _repositoryWith(adapter)
          .checkVerification('secret-of-this-phone');

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(
        request.uri.toString(),
        'http://localhost:8000/api/auth/verification-status/',
      );
      // The name of the field is the one of the backend.
      expect(request.data, {'wait_token': 'secret-of-this-phone'});
      expect(
        session,
        const AuthSession(
          accessToken: 'access-token-1',
          refreshToken: 'refresh-token-1',
        ),
      );
    });

    test('gives back null while the link is not opened', () async {
      final adapter = FakeHttpAdapter.answers(200, _notYet);

      final session = await _repositoryWith(adapter).checkVerification('s');

      expect(session, isNull);
    });

    test(
      'an answer that is not "verified" gives null (never a login)',
      () async {
        for (final body in [
          '{}',
          '[]',
          '',
          '{"verified": "yes"}',
          '{"tokens": {}}',
        ]) {
          final adapter = FakeHttpAdapter.answers(200, body);

          final session = await _repositoryWith(adapter).checkVerification('s');

          expect(session, isNull, reason: 'answer: $body');
        }
      },
    );

    test('"verified" without the tokens is an error, not a login', () async {
      final adapter = FakeHttpAdapter.answers(200, '{"verified": true}');

      await expectLater(
        _repositoryWith(adapter).checkVerification('s'),
        throwsA(isA<ApiException>()),
      );
    });

    test('a dead secret: the sentence of the backend', () async {
      final adapter = FakeHttpAdapter.answers(
        400,
        '{"error": "Invalid or expired wait token."}',
      );

      await expectLater(
        _repositoryWith(adapter).checkVerification('old'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.kind, 'kind', ApiErrorKind.invalid)
              .having(
                (e) => e.message,
                'message',
                'Invalid or expired wait token.',
              ),
        ),
      );
    });

    test('too many questions (429): the exception says so', () async {
      final adapter = FakeHttpAdapter.answers(
        429,
        '{"detail": "Request was throttled. Expected available in 30 seconds."}',
      );

      await expectLater(
        _repositoryWith(adapter).checkVerification('s'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.tooManyRequests,
          ),
        ),
      );
    });

    test('no server: the exception says so', () async {
      await expectLater(
        _repositoryWith(FakeHttpAdapter.down()).checkVerification('s'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.noNetwork,
          ),
        ),
      );
    });
  });

  group('logout', () {
    test('sends the refresh token to POST auth/logout/', () async {
      final adapter = FakeHttpAdapter.answers(
        200,
        '{"message": "Logged out successfully."}',
      );

      await _repositoryWith(adapter).logout(refreshToken: 'refresh-token-1');

      expect(adapter.requests.single.method, 'POST');
      expect(adapter.requests.single.path, 'auth/logout/');
      expect(adapter.requests.single.data, {'refresh': 'refresh-token-1'});
    });

    test('a refresh token that the backend refuses (400): the exception says '
        'invalid', () async {
      final adapter = FakeHttpAdapter.answers(
        400,
        '{"error": "Invalid or expired refresh token."}',
      );

      await expectLater(
        _repositoryWith(adapter).logout(refreshToken: 'old'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.kind, 'kind', ApiErrorKind.invalid)
              .having(
                (e) => e.message,
                'message',
                'Invalid or expired refresh token.',
              ),
        ),
      );
    });

    test('no server: the exception says so', () async {
      await expectLater(
        _repositoryWith(FakeHttpAdapter.down()).logout(refreshToken: 'x'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.noNetwork,
          ),
        ),
      );
    });
  });

  group('resendVerification', () {
    test(
      'sends the email, in lower case, to POST auth/resend-verification/',
      () async {
        final adapter = FakeHttpAdapter.answers(200, '{"message": "sent"}');

        await _repositoryWith(adapter).resendVerification('  Maya@STUDIO.cc ');

        final request = adapter.requests.single;
        expect(request.method, 'POST');
        expect(
          request.uri.toString(),
          'http://localhost:8000/api/auth/resend-verification/',
        );
        expect(request.data, {'email': 'maya@studio.cc'});
      },
    );

    test('no server: the exception says so', () async {
      await expectLater(
        _repositoryWith(FakeHttpAdapter.down())
            .resendVerification('maya@studio.cc'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.noNetwork,
          ),
        ),
      );
    });
  });

  group('login', () {
    test('sends the email in lower case and the password as typed, and gives '
        'back the login', () async {
      final adapter = FakeHttpAdapter.answers(200, _verified);

      final session = await _repositoryWith(adapter)
          .login(email: '  Alice@42.FR ', password: ' Password123! ');

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.uri.toString(), 'http://localhost:8000/api/auth/login/');
      expect(request.data, {
        'email': 'alice@42.fr',
        'password': ' Password123! ',
      });
      expect(
        session,
        const AuthSession(
          accessToken: 'access-token-1',
          refreshToken: 'refresh-token-1',
        ),
      );
    });

    test('a wrong email or password (401)', () async {
      final adapter = FakeHttpAdapter.answers(
        401,
        '{"error": "Invalid email or password."}',
      );

      await expectLater(
        _repositoryWith(adapter).login(email: 'a@b.cc', password: 'x'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.kind, 'kind', ApiErrorKind.unauthorized)
              .having((e) => e.statusCode, 'statusCode', 401),
        ),
      );
    });

    test(
      'an email that is not verified (403 with needs_verification)',
      () async {
        final adapter = FakeHttpAdapter.answers(
          403,
          '{"error": "Email is not verified. Please check your inbox (Mailhog).", '
          '"needs_verification": true}',
        );

        await expectLater(
          _repositoryWith(adapter).login(email: 'a@b.cc', password: 'x'),
          throwsA(
            isA<ApiException>().having(
              (e) => e.kind,
              'kind',
              ApiErrorKind.emailNotVerified,
            ),
          ),
        );
      },
    );

    test('an answer without the tokens is an error, not a login', () async {
      final adapter = FakeHttpAdapter.answers(200, '{"user": {}}');

      await expectLater(
        _repositoryWith(adapter).login(email: 'a@b.cc', password: 'x'),
        throwsA(isA<ApiException>()),
      );
    });

    test('no server: the exception says so', () async {
      await expectLater(
        _repositoryWith(FakeHttpAdapter.down())
            .login(email: 'a@b.cc', password: 'x'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.noNetwork,
          ),
        ),
      );
    });
  });

  group('checkLogin', () {
    test('asks GET auth/me/ and says nothing when the login works', () async {
      final adapter = FakeHttpAdapter.answers(200, '{"id": "a3b3"}');

      await _repositoryWith(adapter).checkLogin();

      final request = adapter.requests.single;
      expect(request.method, 'GET');
      expect(request.uri.toString(), 'http://localhost:8000/api/auth/me/');
    });

    test('a login that the backend refuses (401)', () async {
      final adapter = FakeHttpAdapter.answers(
        401,
        '{"detail": "Given token not valid for any token type"}',
      );

      await expectLater(
        _repositoryWith(adapter).checkLogin(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.unauthorized,
          ),
        ),
      );
    });

    test('a crash of the backend (500) is not a refused login', () async {
      final adapter = FakeHttpAdapter.answers(
        500,
        '<h1>Server Error</h1>',
        'text/html',
      );

      await expectLater(
        _repositoryWith(adapter).checkLogin(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.server,
          ),
        ),
      );
    });

    test('no server: the exception says so', () async {
      await expectLater(
        _repositoryWith(FakeHttpAdapter.down()).checkLogin(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.noNetwork,
          ),
        ),
      );
    });
  });

  group('forgotPassword', () {
    test('sends the email, in lower case and without spaces, to '
        'POST auth/forgot-password/', () async {
      final adapter = FakeHttpAdapter.answers(
        200,
        '{"message": "If that email exists, a password reset link has been sent."}',
      );

      await _repositoryWith(adapter).forgotPassword('  Alice@42.FR ');

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(
        request.uri.toString(),
        'http://localhost:8000/api/auth/forgot-password/',
      );
      expect(request.data, {'email': 'alice@42.fr'});
    });

    test('an address that the backend does not accept (400)', () async {
      final adapter = FakeHttpAdapter.answers(
        400,
        '{"email": ["Enter a valid email address."]}',
      );

      await expectLater(
        _repositoryWith(adapter).forgotPassword('maya@studio..cc'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.kind, 'kind', ApiErrorKind.invalid)
              .having(
                (e) => e.fieldErrors['email'],
                'fieldErrors[email]',
                'Enter a valid email address.',
              ),
        ),
      );
    });

    test('no server: the exception says so', () async {
      await expectLater(
        _repositoryWith(FakeHttpAdapter.down()).forgotPassword('a@b.cc'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.noNetwork,
          ),
        ),
      );
    });
  });

  group('resetPassword', () {
    test('sends the code (without spaces) and the new password to '
        'POST auth/reset-password/', () async {
      final adapter = FakeHttpAdapter.answers(
        200,
        '{"message": "Password has been successfully reset."}',
      );

      await _repositoryWith(
        adapter,
      ).resetPassword(code: ' Xk3-9fT_abc\n', newPassword: ' New Secret 99 ');

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(
        request.uri.toString(),
        'http://localhost:8000/api/auth/reset-password/',
      );
      // The password goes as it was typed.
      expect(request.data, {
        'token': 'Xk3-9fT_abc',
        'new_password': ' New Secret 99 ',
      });
    });

    test('a code that is wrong or too old (400 with an error)', () async {
      final adapter = FakeHttpAdapter.answers(
        400,
        '{"error": "Invalid reset token."}',
      );

      await expectLater(
        _repositoryWith(adapter)
            .resetPassword(code: 'x', newPassword: 'abcd1234'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.kind, 'kind', ApiErrorKind.invalid)
              .having((e) => e.message, 'message', 'Invalid reset token.')
              .having((e) => e.fieldErrors, 'fieldErrors', isEmpty),
        ),
      );
    });

    test('a password that is refused (400 with a field)', () async {
      final adapter = FakeHttpAdapter.answers(
        400,
        '{"new_password": ["Ensure this field has at least 8 characters."]}',
      );

      await expectLater(
        _repositoryWith(adapter).resetPassword(code: 'x', newPassword: 'short'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.fieldErrors['new_password'],
            'fieldErrors[new_password]',
            'Ensure this field has at least 8 characters.',
          ),
        ),
      );
    });

    test('no server: the exception says so', () async {
      await expectLater(
        _repositoryWith(FakeHttpAdapter.down())
            .resetPassword(code: 'x', newPassword: 'abcd1234'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.noNetwork,
          ),
        ),
      );
    });
  });

  group('changePassword', () {
    test('sends the two passwords (as they were typed) to '
        'POST auth/change-password/', () async {
      final adapter = FakeHttpAdapter.answers(
        200,
        '{"message": "Password has been successfully updated.", '
        '"tokens": {"access": "access-9", "refresh": "refresh-9"}}',
      );

      await _repositoryWith(adapter).changePassword(
        currentPassword: ' Old Secret 1 ',
        newPassword: ' New Secret 99 ',
      );

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(
        request.uri.toString(),
        'http://localhost:8000/api/auth/change-password/',
      );
      // The names are the ones of the backend, and nothing is cut.
      expect(request.data, {
        'old_password': ' Old Secret 1 ',
        'new_password': ' New Secret 99 ',
      });
    });

    test('gives the new login of the answer: the change ended every login '
        '(gap G19)', () async {
      final adapter = FakeHttpAdapter.answers(
        200,
        '{"message": "Password has been successfully updated.", '
        '"tokens": {"access": "access-9", "refresh": "refresh-9"}, '
        '"user": {"id": "u-1", "email": "maya@studio.cc"}}',
      );

      final session = await _repositoryWith(adapter)
          .changePassword(currentPassword: 'x', newPassword: 'abcd1234');

      expect(
        session,
        const AuthSession(accessToken: 'access-9', refreshToken: 'refresh-9'),
      );
    });

    test('an answer without a login gives none', () async {
      final adapter = FakeHttpAdapter.answers(
        200,
        '{"message": "Password has been successfully updated."}',
      );

      final session = await _repositoryWith(adapter)
          .changePassword(currentPassword: 'x', newPassword: 'abcd1234');

      expect(session, isNull);
    });

    test('a current password that is wrong (400 with an error)', () async {
      final adapter = FakeHttpAdapter.answers(
        400,
        '{"error": "Incorrect current password."}',
      );

      await expectLater(
        _repositoryWith(adapter)
            .changePassword(currentPassword: 'x', newPassword: 'abcd1234'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.kind, 'kind', ApiErrorKind.invalid)
              .having(
                (e) => e.message,
                'message',
                'Incorrect current password.',
              )
              .having((e) => e.fieldErrors, 'fieldErrors', isEmpty),
        ),
      );
    });

    test('a password that is refused (400 with a field)', () async {
      final adapter = FakeHttpAdapter.answers(
        400,
        '{"new_password": ["Ensure this field has at least 8 characters."]}',
      );

      await expectLater(
        _repositoryWith(adapter)
            .changePassword(currentPassword: 'x', newPassword: 'short'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.fieldErrors['new_password'],
            'fieldErrors[new_password]',
            'Ensure this field has at least 8 characters.',
          ),
        ),
      );
    });

    test('no server: the exception says so', () async {
      await expectLater(
        _repositoryWith(FakeHttpAdapter.down())
            .changePassword(currentPassword: 'x', newPassword: 'abcd1234'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.noNetwork,
          ),
        ),
      );
    });
  });

  group('socialLogin', () {
    test('sends the provider and the token to POST auth/social/, and gives '
        'back the login', () async {
      final adapter = FakeHttpAdapter.answers(200, _verified);

      final session = await _repositoryWith(
        adapter,
      ).socialLogin(provider: 'google', token: 'dev-google-token:alice@42.fr');

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.uri.toString(), 'http://localhost:8000/api/auth/social/');
      expect(request.data, {
        'provider': 'google',
        'token': 'dev-google-token:alice@42.fr',
      });
      expect(
        session,
        const AuthSession(
          accessToken: 'access-token-1',
          refreshToken: 'refresh-token-1',
        ),
      );
    });

    test('a token that the backend refuses (400)', () async {
      final adapter = FakeHttpAdapter.answers(
        400,
        '{"error": "Failed to verify google token."}',
      );

      await expectLater(
        _repositoryWith(adapter).socialLogin(provider: 'google', token: 'x'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.kind, 'kind', ApiErrorKind.invalid)
              .having(
                (e) => e.message,
                'message',
                'Failed to verify google token.',
              ),
        ),
      );
    });

    test('an answer without the tokens is an error, not a login', () async {
      // (The backend answers like this when a signed-in user LINKS an account.)
      final adapter = FakeHttpAdapter.answers(
        200,
        '{"message": "Google account linked successfully.", "user": {}}',
      );

      await expectLater(
        _repositoryWith(adapter).socialLogin(provider: 'google', token: 'x'),
        throwsA(isA<ApiException>()),
      );
    });

    test('no server: the exception says so', () async {
      await expectLater(
        _repositoryWith(FakeHttpAdapter.down())
            .socialLogin(provider: 'google', token: 'x'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.noNetwork,
          ),
        ),
      );
    });
  });
}
