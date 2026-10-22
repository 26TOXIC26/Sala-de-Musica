import 'dart:async';

import 'package:app/core/api/api_client.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:app/data/auth_controller.dart';
import 'package:app/data/auth_session.dart';
import 'package:app/data/social_login.dart';
import 'package:app/data/social_sign_in_cancelled.dart';
import 'package:app/data/social_token_source.dart';
import 'package:app/data/token_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_backend.dart';
import '../helpers/fake_http_adapter.dart';
import '../helpers/memory_token_store.dart';
import '../helpers/pump_app.dart';

// What the Google and Facebook buttons do (mini phase 1.18): get a token, send it
// to `POST auth/social/`, and save the login. What the real backend answers:
const _answer = '''
{
  "tokens": {"refresh": "refresh-social", "access": "access-social"},
  "user": {"id": "a3b3", "email": "alice@42.fr", "display_name": "Alice",
           "avatar_url": null, "is_email_verified": true}
}
''';
const _refused = '{"error": "Failed to verify google token."}';

const _session = AuthSession(
  accessToken: 'access-social',
  refreshToken: 'refresh-social',
);

/// A source of tokens that throws.
class _BrokenTokenSource implements SocialTokenSource {
  @override
  Future<String?> tokenFor(String provider) async => throw StateError('no SDK');
}

/// A source of tokens for a user who closes the window of Google.
class _CancelledTokenSource implements SocialTokenSource {
  @override
  Future<String?> tokenFor(String provider) async =>
      throw const SocialSignInCancelled();
}

Future<({ProviderContainer container, MemoryTokenStore store})> _start({
  required HttpClientAdapter adapter,
  SocialTokenSource source = const DevSocialTokenSource(),
}) async {
  final store = MemoryTokenStore();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(await fakePreferences()),
      clientInfoProvider.overrideWithValue(fakeClientInfo),
      httpClientAdapterProvider.overrideWithValue(adapter),
      tokenStoreProvider.overrideWithValue(store),
      socialTokenSourceProvider.overrideWithValue(source),
    ],
  );
  addTearDown(container.dispose);
  await container.read(authControllerProvider.future);
  return (container: container, store: store);
}

Future<SocialLoginResult> _run(
  ProviderContainer container,
  String provider, {
  bool Function()? stillHere,
}) {
  return container
      .read(socialLoginProvider)
      .run(provider, stillHere: stillHere ?? () => true);
}

void main() {
  group('a good sign-in', () {
    test('sends the dev token of the provider to POST auth/social/', () async {
      final adapter = FakeHttpAdapter.answers(200, _answer);
      final app = await _start(adapter: adapter);

      await _run(app.container, 'google');
      await _run(app.container, 'facebook');

      expect(adapter.requests, hasLength(2));
      expect(adapter.requests[0].method, 'POST');
      expect(adapter.requests[0].path, 'auth/social/');
      expect(adapter.requests[0].data, {
        'provider': 'google',
        'token': 'dev-google-token:alice@42.fr',
      });
      expect(adapter.requests[1].data, {
        'provider': 'facebook',
        'token': 'dev-facebook-token:alice@42.fr',
      });
    });

    test('saves the login and says so', () async {
      final app = await _start(adapter: FakeHttpAdapter.answers(200, _answer));

      final result = await _run(app.container, 'google');

      expect(result.outcome, SocialLoginOutcome.signedIn);
      expect(app.store.session, _session);
      expect(app.container.read(authControllerProvider).value, _session);
    });

    test('a user who is not signed in sends no token with it', () async {
      final adapter = FakeHttpAdapter.answers(200, _answer);
      final app = await _start(adapter: adapter);

      await _run(app.container, 'google');

      // With a token the backend would LINK the account instead of signing in.
      expect(adapter.requests.single.headers['Authorization'], isNull);
    });
  });

  group('a version that cannot sign in', () {
    test('says so, and asks nobody', () async {
      final adapter = FakeHttpAdapter.answers(200, _answer);
      final app = await _start(
        adapter: adapter,
        source: const NoSocialTokenSource(),
      );

      final google = await _run(app.container, 'google');
      final facebook = await _run(app.container, 'facebook');

      expect(google.outcome, SocialLoginOutcome.unavailable);
      expect(
        google.message,
        'Google sign-in is not available in this version yet.',
      );
      expect(
        facebook.message,
        'Facebook sign-in is not available in this version yet.',
      );
      expect(adapter.requests, isEmpty);
      expect(app.store.session, isNull);
    });

    test('a source that fails is a problem, not a crash', () async {
      final app = await _start(
        adapter: FakeHttpAdapter.answers(200, _answer),
        source: _BrokenTokenSource(),
      );

      final result = await _run(app.container, 'google');

      expect(result.outcome, SocialLoginOutcome.failed);
      expect(
        result.message,
        'Could not start the sign-in with Google. Try again.',
      );
      expect(app.store.session, isNull);
    });
  });

  group('a user who closes the window of Google', () {
    test('is a cancel: no message, no call, no login', () async {
      final adapter = FakeHttpAdapter.answers(200, _answer);
      final app = await _start(
        adapter: adapter,
        source: _CancelledTokenSource(),
      );

      final result = await _run(app.container, 'google');

      expect(result.outcome, SocialLoginOutcome.cancelled);
      expect(result.message, isNull);
      expect(adapter.requests, isEmpty);
      expect(app.store.session, isNull);
    });
  });

  group('a token that is already there (the button of Google, on the web)', () {
    Future<SocialLoginResult> runWithToken(
      ProviderContainer container, {
      bool Function()? stillHere,
    }) {
      return container
          .read(socialLoginProvider)
          .runWithToken(
            'google',
            'id-token-from-the-button',
            stillHere: stillHere ?? () => true,
          );
    }

    test('is sent as it is, and the login is saved', () async {
      final adapter = FakeHttpAdapter.answers(200, _answer);
      // The source is not asked: the token came by itself.
      final app = await _start(adapter: adapter, source: _BrokenTokenSource());

      final result = await runWithToken(app.container);

      expect(result.outcome, SocialLoginOutcome.signedIn);
      expect(adapter.requests.single.path, 'auth/social/');
      expect(adapter.requests.single.data, {
        'provider': 'google',
        'token': 'id-token-from-the-button',
      });
      expect(app.store.session, _session);
    });

    test('a token that the backend refuses (400): our own sentence', () async {
      final app = await _start(adapter: FakeHttpAdapter.answers(400, _refused));

      final result = await runWithToken(app.container);

      expect(result.outcome, SocialLoginOutcome.failed);
      expect(result.message, 'Could not sign in with Google. Try again.');
      expect(app.store.session, isNull);
    });

    test('a page that was closed: not signed in behind its back', () async {
      final app = await _start(adapter: FakeHttpAdapter.answers(200, _answer));

      final result = await runWithToken(app.container, stillHere: () => false);

      expect(result.outcome, SocialLoginOutcome.abandoned);
      expect(app.store.session, isNull);
    });
  });

  group('the backend says no', () {
    test('a token that it refuses (400): our own sentence', () async {
      final app = await _start(adapter: FakeHttpAdapter.answers(400, _refused));

      final result = await _run(app.container, 'google');

      expect(result.outcome, SocialLoginOutcome.failed);
      expect(result.message, 'Could not sign in with Google. Try again.');
      expect(app.store.session, isNull);
      expect(app.container.read(authControllerProvider).value, isNull);
    });

    test('no network: the sentence of the app', () async {
      final app = await _start(adapter: FakeHttpAdapter.down());

      final result = await _run(app.container, 'facebook');

      expect(result.outcome, SocialLoginOutcome.failed);
      expect(result.message, startsWith("Can't reach the server"));
    });

    test('a crash of the backend (500)', () async {
      final app = await _start(
        adapter: FakeHttpAdapter.answers(
          500,
          '<h1>Server Error</h1>',
          'text/html',
        ),
      );

      final result = await _run(app.container, 'google');

      expect(result.outcome, SocialLoginOutcome.failed);
      expect(
        result.message,
        'The server has a problem. Try again in a moment.',
      );
    });

    test('an answer without the tokens is not a login', () async {
      final app = await _start(
        adapter: FakeHttpAdapter.answers(200, '{"message": "linked"}'),
      );

      final result = await _run(app.container, 'google');

      expect(result.outcome, SocialLoginOutcome.failed);
      expect(app.store.session, isNull);
    });
  });

  group('a page that was closed', () {
    test('the user is not signed in behind their back', () async {
      final answerNow = Completer<void>();
      final adapter = FakeHttpAdapter((options) async {
        await answerNow.future;
        return jsonAnswer(_answer, 200);
      });
      final app = await _start(adapter: adapter);
      var open = true;

      final running = _run(app.container, 'google', stillHere: () => open);
      open = false;
      answerNow.complete();
      final result = await running;

      expect(result.outcome, SocialLoginOutcome.abandoned);
      expect(app.store.session, isNull);
      expect(app.container.read(authControllerProvider).value, isNull);
    });
  });
}
