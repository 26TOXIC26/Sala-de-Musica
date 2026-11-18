import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'google_sign_in_service.dart';

const String defaultDevSocialEmail = String.fromEnvironment(
  'DEV_SOCIAL_EMAIL',
  defaultValue: 'alice@42.fr',
);

abstract class SocialTokenSource {
  Future<String?> tokenFor(String provider);
}

class DevSocialTokenSource implements SocialTokenSource {
  const DevSocialTokenSource({this.email = defaultDevSocialEmail});

  final String email;

  @override
  Future<String?> tokenFor(String provider) async =>
      'dev-$provider-token:$email';
}

class NoSocialTokenSource implements SocialTokenSource {
  const NoSocialTokenSource();

  @override
  Future<String?> tokenFor(String provider) async => null;
}

class GoogleSocialTokenSource implements SocialTokenSource {
  const GoogleSocialTokenSource({required this.google});

  final GoogleSignInService google;

  @override
  Future<String?> tokenFor(String provider) async {
    return provider == 'google' ? google.signIn() : null;
  }
}

SocialTokenSource createSocialTokenSource({
  required bool isRelease,
  GoogleSignInService? google,
}) {
  if (google != null) return GoogleSocialTokenSource(google: google);
  return isRelease ? const NoSocialTokenSource() : const DevSocialTokenSource();
}

final socialTokenSourceProvider = Provider<SocialTokenSource>((ref) {
  return createSocialTokenSource(
    isRelease: kReleaseMode,
    google: ref.watch(googleSignInServiceProvider),
  );
});
