import 'package:app/data/social_token_source.dart';
import 'package:flutter_test/flutter_test.dart';

// Where the token of a social sign-in comes from (mini phase 1.18).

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
  });
}
