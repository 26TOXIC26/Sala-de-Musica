import 'package:app/data/google_sign_in_service.dart';
import 'package:app/data/social_sign_in_cancelled.dart';
import 'package:app/data/social_token_source.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_google_sign_in_service.dart';

// Where the token of a social sign-in comes from (mini phase 1.18, and the real
// Google token of 1.20).

void main() {
  group('DevSocialTokenSource', () {
    test(
      'gives the dev token of the backend: dev-<provider>-token:<email>',
      () async {
        const source = DevSocialTokenSource();

        expect(await source.tokenFor('google'), 'dev-google-token:alice@42.fr');
        expect(
          await source.tokenFor('facebook'),
          'dev-facebook-token:alice@42.fr',
        );
      },
    );

    test('can sign in as another user', () async {
      const source = DevSocialTokenSource(email: 'bob@42.fr');

      expect(await source.tokenFor('google'), 'dev-google-token:bob@42.fr');
    });

    test('alice is the user of `make seed`', () {
      // (Without `--dart-define=DEV_SOCIAL_EMAIL=...`.)
      expect(defaultDevSocialEmail, 'alice@42.fr');
    });
  });

  group('NoSocialTokenSource', () {
    test('gives no token: this version cannot sign in yet', () async {
      const source = NoSocialTokenSource();

      expect(await source.tokenFor('google'), isNull);
      expect(await source.tokenFor('facebook'), isNull);
    });
  });

  group('GoogleSocialTokenSource', () {
    test('Google: the token that the Google sign-in gives', () async {
      final google = FakeGoogleSignInService(token: 'real-id-token');
      final source = GoogleSocialTokenSource(
        google: google,
        others: const DevSocialTokenSource(),
      );

      expect(await source.tokenFor('google'), 'real-id-token');
      expect(google.signInCalls, 1);
    });

    test('Facebook: the other source, and Google is not asked', () async {
      final google = FakeGoogleSignInService();
      final source = GoogleSocialTokenSource(
        google: google,
        others: const DevSocialTokenSource(email: 'bob@42.fr'),
      );

      expect(await source.tokenFor('facebook'), 'dev-facebook-token:bob@42.fr');
      expect(google.signInCalls, 0);
    });

    test('a user who closes the window of Google is a cancel', () async {
      final google = FakeGoogleSignInService()
        ..signInError = const SocialSignInCancelled();
      final source = GoogleSocialTokenSource(
        google: google,
        others: const NoSocialTokenSource(),
      );

      expect(source.tokenFor('google'), throwsA(isA<SocialSignInCancelled>()));
    });
  });

  group('createSocialTokenSource', () {
    test('the release app never has the dev token', () {
      expect(
        createSocialTokenSource(isRelease: true),
        isA<NoSocialTokenSource>(),
      );
    });

    test('the other builds (debug, profile) have it', () {
      expect(
        createSocialTokenSource(isRelease: false),
        isA<DevSocialTokenSource>(),
      );
    });

    test('with a Google client ID the release app signs in with Google, and '
        'only with Google', () async {
      final source = createSocialTokenSource(
        isRelease: true,
        google: FakeGoogleSignInService(token: 'real-id-token'),
      );

      expect(await source.tokenFor('google'), 'real-id-token');
      expect(await source.tokenFor('facebook'), isNull);
    });

    test('with a Google client ID a debug app signs in with Google, and uses '
        'the dev token for Facebook', () async {
      final source = createSocialTokenSource(
        isRelease: false,
        google: FakeGoogleSignInService(token: 'real-id-token'),
      );

      expect(await source.tokenFor('google'), 'real-id-token');
      expect(
        await source.tokenFor('facebook'),
        'dev-facebook-token:alice@42.fr',
      );
    });
  });

  group('socialTokenSourceProvider', () {
    test('without a Google client ID: the dev token (the tests are not the '
        'release app)', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final source = container.read(socialTokenSourceProvider);

      expect(source, isA<DevSocialTokenSource>());
      expect(await source.tokenFor('google'), 'dev-google-token:alice@42.fr');
    });

    test('with the Google sign-in: Google gives its own token', () async {
      final container = ProviderContainer(
        overrides: [
          googleSignInServiceProvider.overrideWithValue(
            FakeGoogleSignInService(token: 'real-id-token'),
          ),
        ],
      );
      addTearDown(container.dispose);

      final source = container.read(socialTokenSourceProvider);

      expect(await source.tokenFor('google'), 'real-id-token');
    });
  });
}
