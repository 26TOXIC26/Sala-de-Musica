import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The email that the **dev token** signs in as. `alice@42.fr` is the user that
/// `make seed` makes. To use another one, start the app with
/// `--dart-define=DEV_SOCIAL_EMAIL=bob@42.fr`.
const String defaultDevSocialEmail = String.fromEnvironment(
  'DEV_SOCIAL_EMAIL',
  defaultValue: 'alice@42.fr',
);

/// Where the token of a social sign-in (Google, Facebook) comes from.
///
/// The backend wants a token that Google or Facebook gave to the user, and it
/// checks it with them. This class is the door to get that token: the app does
/// not care how. A test gives a fake one.
abstract class SocialTokenSource {
  /// The token for [provider] (`'google'` or `'facebook'`), or `null` when this
  /// version of the app cannot get one.
  Future<String?> tokenFor(String provider);
}

/// A token for development: `dev-google-token:alice@42.fr`.
///
/// While the backend runs with `DEBUG=True` it accepts this text instead of a
/// real token, and signs in the user of that email (plan.md 5.1, gap G7). It
/// lets us build and try the whole sign-in before Google Cloud is set up.
class DevSocialTokenSource implements SocialTokenSource {
  const DevSocialTokenSource({this.email = defaultDevSocialEmail});

  /// The email to sign in as.
  final String email;

  @override
  Future<String?> tokenFor(String provider) async =>
      'dev-$provider-token:$email';
}

/// No token at all: this version of the app cannot sign in with Google or
/// Facebook yet. (The release app, until the real Google sign-in of mini phase
/// 1.20.)
class NoSocialTokenSource implements SocialTokenSource {
  const NoSocialTokenSource();

  @override
  Future<String?> tokenFor(String provider) async => null;
}

/// The source for a kind of build: the release app never sends a dev token (the
/// backend of a real server refuses it, and a user must never have it); every
/// other build (debug, profile) does.
SocialTokenSource createSocialTokenSource({required bool isRelease}) {
  return isRelease ? const NoSocialTokenSource() : const DevSocialTokenSource();
}

/// The source that the app uses. A test puts a fake one (`overrideWithValue`).
final socialTokenSourceProvider = Provider<SocialTokenSource>((ref) {
  return createSocialTokenSource(isRelease: kReleaseMode);
});
