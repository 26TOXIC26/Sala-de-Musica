import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_exception.dart';
import 'auth_controller.dart';
import 'auth_repository.dart';
import 'auth_session.dart';
import 'social_sign_in_cancelled.dart';
import 'social_token_source.dart';

/// How a try to sign in with Google or Facebook ended.
enum SocialLoginOutcome {
  /// The backend said yes: the user is signed in (the login is saved).
  signedIn,

  /// This version of the app cannot sign in with that provider yet.
  unavailable,

  /// It did not work: [SocialLoginResult.message] says why.
  failed,

  /// The page was closed while we waited, so nothing was done.
  abandoned,

  /// The user closed the window of Google without choosing. No message: it is
  /// not a problem.
  cancelled,
}

/// The end of a try, and its message when there is one to show.
class SocialLoginResult {
  const SocialLoginResult(this.outcome, [this.message]);

  final SocialLoginOutcome outcome;

  /// A sentence for the user (for `unavailable` and `failed`).
  final String? message;
}

/// What the Google and Facebook buttons do (Welcome, Register and Log in use it):
/// get a token, send it to `POST auth/social/`, and save the login.
///
/// It does not use `ref`, so it is safe after a wait: a page cannot use `ref`
/// once it is closed.
class SocialLogin {
  SocialLogin({
    required this.tokenSource,
    required this.repository,
    required this.auth,
  });

  final SocialTokenSource tokenSource;
  final AuthRepository repository;
  final AuthController auth;

  /// Signs in with [provider] (`'google'` or `'facebook'`).
  ///
  /// [stillHere] tells if the page that started this is still open. If it is not
  /// when the answer comes, the user is **not** signed in behind their back.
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

  /// The second half of [run], for a token that we already have: the button that
  /// Google draws on the web gives the token by itself, nobody asked for it.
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
        // A 400 means that the provider (or the backend) did not accept the
        // token. The words of the backend are technical, so we say it our way.
        // The other problems (no network, a crash, too many tries) have their
        // own sentence.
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

  /// `google` becomes `Google`.
  static String _displayName(String provider) {
    return provider.isEmpty
        ? provider
        : provider[0].toUpperCase() + provider.substring(1);
  }
}

/// The action of the buttons, ready for a page to use
/// (`ref.read(socialLoginProvider)`).
final socialLoginProvider = Provider<SocialLogin>((ref) {
  return SocialLogin(
    tokenSource: ref.watch(socialTokenSourceProvider),
    repository: ref.watch(authRepositoryProvider),
    // The notifier is the same object for the whole life of the app, so a page
    // can use it after a wait.
    auth: ref.read(authControllerProvider.notifier),
  );
});
