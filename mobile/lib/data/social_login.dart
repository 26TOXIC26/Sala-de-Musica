import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_exception.dart';
import 'auth_controller.dart';
import 'auth_repository.dart';
import 'auth_session.dart';
import 'social_sign_in_cancelled.dart';
import 'social_token_source.dart';

enum SocialLoginOutcome { signedIn, unavailable, failed, abandoned, cancelled }

class SocialLoginResult {
  const SocialLoginResult(this.outcome, [this.message]);

  final SocialLoginOutcome outcome;

  final String? message;
}

class SocialLogin {
  SocialLogin({
    required this.tokenSource,
    required this.repository,
    required this.auth,
  });

  final SocialTokenSource tokenSource;
  final AuthRepository repository;
  final AuthController auth;

  Future<SocialLoginResult> run(
    String provider, {
    required bool Function() stillHere,
  }) async {
    final name = _displayName(provider);

    final String? token;
    try {
      token = await tokenSource.tokenFor(provider);
    } on SocialSignInCancelled {
      return const SocialLoginResult(SocialLoginOutcome.cancelled);
    } catch (_) {
      return SocialLoginResult(
        SocialLoginOutcome.failed,
        'Could not start the sign-in with $name. Try again.',
      );
    }
    if (token == null) {
      return SocialLoginResult(
        SocialLoginOutcome.unavailable,
        '$name sign-in is not available in this version yet.',
      );
    }

    return runWithToken(provider, token, stillHere: stillHere);
  }

  Future<SocialLoginResult> runWithToken(
    String provider,
    String token, {
    required bool Function() stillHere,
  }) async {
    final name = _displayName(provider);

    final AuthSession session;
    try {
      session = await repository.socialLogin(provider: provider, token: token);
    } catch (error) {
      final problem = ApiException.from(error);
      return SocialLoginResult(
        SocialLoginOutcome.failed,
        problem.kind == ApiErrorKind.invalid
            ? 'Could not sign in with $name. Try again.'
            : problem.message,
      );
    }

    if (!stillHere()) {
      return const SocialLoginResult(SocialLoginOutcome.abandoned);
    }

    await auth.signIn(session);
    return const SocialLoginResult(SocialLoginOutcome.signedIn);
  }

  static String _displayName(String provider) {
    return provider.isEmpty
        ? provider
        : provider[0].toUpperCase() + provider.substring(1);
  }
}

final socialLoginProvider = Provider<SocialLogin>((ref) {
  return SocialLogin(
    tokenSource: ref.watch(socialTokenSourceProvider),
    repository: ref.watch(authRepositoryProvider),
    auth: ref.read(authControllerProvider.notifier),
  );
});
