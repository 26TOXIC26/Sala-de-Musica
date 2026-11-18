import 'package:app/core/api/api_exception.dart';
import 'package:app/data/auth_repository.dart';
import 'package:app/data/linked_accounts.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_http_adapter.dart';

// What the backend says about the linked social accounts (`linked_providers`, `linked_accounts`), and the
// call that links Google (subject V.1).

AuthRepository _repository(FakeHttpAdapter adapter) => AuthRepository(
  Dio(BaseOptions(baseUrl: 'http://localhost:8000/api/'))
    ..httpClientAdapter = adapter,
);

void main() {
  group('LinkedAccounts.fromUser', () {
    test('a user with a linked Google, and its email', () {
      final accounts = LinkedAccounts.fromUser({
        'email': 'maya@studio.cc',
        'linked_providers': ['google'],
        'linked_accounts': [
          {'provider': 'google', 'email': 'maya.music@gmail.com'},
        ],
      });

      expect(accounts.google, isTrue);
      expect(accounts.providers, ['google']);
      expect(accounts.googleEmail, 'maya.music@gmail.com');
    });

    test('nothing linked', () {
      final accounts = LinkedAccounts.fromUser({
        'linked_providers': <Object?>[],
        'linked_accounts': <Object?>[],
      });

      expect(accounts, LinkedAccounts.none);
      expect(accounts.google, isFalse);
      expect(accounts.googleEmail, isNull);
    });

    test('an answer that does not look right counts as nothing linked', () {
      for (final odd in <Object?>[null, 'text', 3, <Object?>[]]) {
        expect(
          LinkedAccounts.fromUser(odd),
          LinkedAccounts.none,
          reason: '$odd',
        );
      }
      expect(
        LinkedAccounts.fromUser({'linked_providers': 'google'}),
        LinkedAccounts.none,
      );
      expect(
        LinkedAccounts.fromUser({
          'linked_providers': ['google', 3, '', null],
        }).providers,
        ['google'],
      );
    });

    test('a Google account with no email (linked before the backend kept it): no email', () {
      final accounts = LinkedAccounts.fromUser({
        'linked_providers': ['google'],
        'linked_accounts': [
          {'provider': 'google', 'email': null},
        ],
      });

      expect(accounts.google, isTrue);
      expect(accounts.googleEmail, isNull);
    });

    test('the email is the one of the first Google account that has one', () {
      final accounts = LinkedAccounts.fromUser({
        'linked_providers': ['facebook', 'google'],
        'linked_accounts': [
          {'provider': 'facebook', 'email': 'maya@facebook.com'},
          {'provider': 'google', 'email': ''},
          {'provider': 'google', 'email': 'second@gmail.com'},
          {'provider': 'google', 'email': 'third@gmail.com'},
        ],
      });

      expect(accounts.googleEmail, 'second@gmail.com');
    });
  });

  group('the calls', () {
    test('linkSocial sends the token and reads the new list', () async {
      final adapter = FakeHttpAdapter.answers(
        200,
        '{"message": "Google account linked successfully.", "user": '
        '{"linked_providers": ["google"], "linked_accounts": '
        '[{"provider": "google", "email": "maya.music@gmail.com"}]}}',
      );

      final linked = await _repository(adapter)
          .linkSocial(provider: 'google', token: 'google-id-token-1');

      expect(adapter.requests.single.path, 'auth/social/');
      expect(adapter.requests.single.data, {
        'provider': 'google',
        'token': 'google-id-token-1',
      });
      expect(linked.googleEmail, 'maya.music@gmail.com');
    });

    test(
      'an answer with a login (the call went without the login) is not a link',
      () async {
        final adapter = FakeHttpAdapter.answers(
          200,
          '{"tokens": {"access": "a", "refresh": "r"}, "user": {"linked_providers": ["google"]}}',
        );

        expect(
          _repository(adapter)
              .linkSocial(provider: 'google', token: 'google-id-token-1'),
          throwsA(isA<ApiException>()),
        );
      },
    );

    test(
      'a refusal of the backend is an ApiException with its sentence',
      () async {
        final adapter = FakeHttpAdapter.answers(
          400,
          '{"error": "This social account is already linked to another profile."}',
        );

        final error = await _repository(adapter)
            .linkSocial(provider: 'google', token: 't')
            .then<Object?>((_) => null, onError: (Object error) => error);

        expect(error, isA<ApiException>());
        final problem = error! as ApiException;
        expect(problem.kind, ApiErrorKind.invalid);
        expect(problem.message, contains('another profile'));
      },
    );

    test('fetchLinkedAccounts reads auth/me/', () async {
      final adapter = FakeHttpAdapter.answers(
        200,
        '{"email": "maya@studio.cc", "linked_providers": ["google"], '
        '"linked_accounts": [{"provider": "google", "email": null}]}',
      );

      final accounts = await _repository(adapter).fetchLinkedAccounts();

      expect(adapter.requests.single.method, 'GET');
      expect(adapter.requests.single.path, 'auth/me/');
      expect(accounts.google, isTrue);
      expect(accounts.googleEmail, isNull);
    });
  });
}
