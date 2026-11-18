import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'social_sign_in_cancelled.dart';

/// The OAuth client ID of our app at Google (a **web** client, made in Google
/// Cloud: see `plan.md` 5.1). It comes from `--dart-define=GOOGLE_CLIENT_ID=...`,
/// and `make mobile-run` reads it from `.env` for you. It is **never written in the
/// code**: a key lives only in `.env`, which git does not keep (the subject, V.8).
///
/// Empty means that the real Google sign-in is off: the app uses the dev token,
/// and the release app says "not available".
const String googleClientId = String.fromEnvironment('GOOGLE_CLIENT_ID');

/// What the app needs from the Google sign-in. The real one is
/// [PluginGoogleSignInService] (it uses the plugin `google_sign_in`). A test
/// gives a fake one.
///
/// The phone and the web do not work the same way:
/// - **On a phone** our own Google button calls [signIn]: the window of Google
///   opens, and the ID token comes back.
/// - **On the web** Google does not allow that. Only the button that Google
///   draws itself can start the sign-in, so the page shows that button, and the
///   ID tokens that it gives come through [tokens].
abstract class GoogleSignInService {
  /// `true` on the web: the page must show the button that Google draws.
  bool get needsRenderedButton;

  /// Completes when the plugin is started. It fails when it cannot start (for
  /// example the web has no network, so Google's script did not load).
  Future<void> get ready;

  /// The ID tokens that the button of Google gives (the web). It is the same
  /// stream every time, and it never ends.
  Stream<String> get tokens;

  /// Opens the window of Google and gives the ID token (the phone).
  ///
  /// Throws [SocialSignInCancelled] when the user closes the window.
  Future<String> signIn();

  /// Makes Google forget the account that the user chose, so that the next
  /// sign-in asks again (mini phase 2.2: Log out calls it). It can fail, or be
  /// slow (no network): the caller must not wait for it for long.
  Future<void> signOut();
}

/// The real service: it talks to the plugin `google_sign_in`.
class PluginGoogleSignInService implements GoogleSignInService {
  PluginGoogleSignInService({required this.clientId});

  /// The web client ID of our app.
  final String clientId;

  Future<void>? _ready;
  Stream<String>? _tokens;

  @override
  bool get needsRenderedButton => !GoogleSignIn.instance.supportsAuthenticate();

  /// Starts the plugin the first time, and gives the same answer after that (the
  /// plugin must be started only once).
  @override
  Future<void> get ready {
    return _ready ??= GoogleSignIn.instance.initialize(
      // The web wants the client ID for itself. A phone wants the web client ID
      // as `serverClientId`: that is what makes Google give an ID token that a
      // server (our backend) can check.
      clientId: kIsWeb ? clientId : null,
      serverClientId: kIsWeb ? null : clientId,
    );
  }

  @override
  Stream<String> get tokens => _tokens ??= _idTokens().asBroadcastStream();

  Stream<String> _idTokens() async* {
    await ready;
    yield* GoogleSignIn.instance.authenticationEvents
        // A problem that Google reports (a closed window, a bad client ID...)
        // must not stop the stream: the user can try again.
        .handleError((Object _) {})
        .expand((event) {
          final token = event is GoogleSignInAuthenticationEventSignIn
              ? event.user.authentication.idToken
              : null;
          return token == null ? const <String>[] : [token];
        });
  }

  @override
  Future<String> signIn() async {
    if (needsRenderedButton) {
      throw UnsupportedError(
        'On the web the sign-in starts from the button that Google draws.',
      );
    }
    await ready;
    try {
      final account = await GoogleSignIn.instance.authenticate(
        scopeHint: const ['email'],
      );
      final token = account.authentication.idToken;
      if (token == null) {
        throw StateError('Google did not give an ID token.');
      }
      return token;
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        throw const SocialSignInCancelled();
      }
      rethrow;
    }
  }

  @override
  Future<void> signOut() async {
    await ready;
    await GoogleSignIn.instance.signOut();
  }
}

/// The Google sign-in of the app, or `null` when there is no client ID (see
/// [googleClientId]). A test puts a fake one (`overrideWithValue`).
final googleSignInServiceProvider = Provider<GoogleSignInService?>((ref) {
  if (googleClientId.isEmpty) return null;
  return PluginGoogleSignInService(clientId: googleClientId);
});
