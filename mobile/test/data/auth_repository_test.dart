import 'package:app/core/api/api_client.dart';
import 'package:app/core/api/api_exception.dart';
import 'package:app/data/auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_http_adapter.dart';
import '../helpers/pump_app.dart';

// What the real backend answers to `POST auth/register/` (checked in 1.7).
const _created = '''
{
  "message": "Registration successful. A verification email has been sent.",
  "user": {
    "id": "a3b3a32a-a933-4ec2-bd2d-edc6acd61c68",
    "email": "Maya@studio.cc",
    "display_name": "Maya",
    "avatar_url": null,
    "is_email_verified": false
  }
}
''';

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

    test('gives back the email as the backend saved it', () async {
      // The answer says `Maya@studio.cc`: that one is used, whatever we sent.
      final adapter = FakeHttpAdapter.answers(201, _created);

      final email = await _repositoryWith(adapter).register(
        email: 'maya@studio.cc',
        password: 'secret1234',
        displayName: 'Maya',
      );

      expect(email, 'Maya@studio.cc');
    });

    test('keeps the email that we sent when the answer has none', () async {
      for (final body in ['{}', '{"user": {}}', '{"user": 5}', '[]', '']) {
        final adapter = FakeHttpAdapter.answers(201, body);

        final email = await _repositoryWith(adapter).register(
          email: ' Maya@Studio.cc ',
          password: 'secret1234',
          displayName: 'Maya',
        );

        expect(email, 'maya@studio.cc', reason: 'answer: $body');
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
}
