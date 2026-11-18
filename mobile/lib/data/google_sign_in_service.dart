import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'social_sign_in_cancelled.dart';

const String googleClientId = String.fromEnvironment('GOOGLE_CLIENT_ID');

abstract class GoogleSignInService {
  bool get needsRenderedButton;

  Future<void> get ready;

  Stream<String> get tokens;

  Future<String> signIn();

  Future<void> signOut();
}

class PluginGoogleSignInService implements GoogleSignInService {
  PluginGoogleSignInService({required this.clientId});

  final String clientId;

  Future<void>? _ready;
  Stream<String>? _tokens;

  @override
  bool get needsRenderedButton => !GoogleSignIn.instance.supportsAuthenticate();

  @override
  Future<void> get ready {
    return _ready ??= GoogleSignIn.instance.initialize(
      clientId: kIsWeb ? clientId : null,
      serverClientId: kIsWeb ? null : clientId,
    );
  }

  @override
  Stream<String> get tokens => _tokens ??= _idTokens().asBroadcastStream();

  Stream<String> _idTokens() async* {
    await ready;
    yield* GoogleSignIn.instance.authenticationEvents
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

final googleSignInServiceProvider = Provider<GoogleSignInService?>((ref) {
  if (googleClientId.isEmpty) return null;
  return PluginGoogleSignInService(clientId: googleClientId);
});
