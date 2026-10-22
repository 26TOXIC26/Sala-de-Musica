import 'dart:async';

import 'package:app/data/google_sign_in_service.dart';

/// A fake Google sign-in for the tests, so no test opens a window of Google.
///
/// - On a phone ([needsRenderedButton] false) the test taps our own Google
///   button, and [signIn] gives [token] (or throws [signInError]).
/// - On the web ([needsRenderedButton] true) the test pretends that the button of
///   Google gave an ID token: `service.giveToken('...')`.
class FakeGoogleSignInService implements GoogleSignInService {
  FakeGoogleSignInService({
    this.needsRenderedButton = false,
    Future<void>? ready,
    this.token = 'google-id-token-1',
  }) : ready = ready ?? Future<void>.value();

  @override
  final bool needsRenderedButton;

  @override
  final Future<void> ready;

  /// What [signIn] gives.
  String token;

  /// When it is not `null`, [signIn] throws it.
  Object? signInError;

  /// While it is not completed, [signIn] waits (to look at the spinner).
  Completer<void>? signInWaits;

  /// How many times [signIn] was called.
  int signInCalls = 0;

  final _tokens = StreamController<String>.broadcast();

  /// Pretends that the button of Google gave [idToken].
  void giveToken(String idToken) => _tokens.add(idToken);

  /// How many listeners the page has on [tokens] (a button that is gone must have
  /// stopped listening).
  bool get hasListener => _tokens.hasListener;

  @override
  Stream<String> get tokens => _tokens.stream;

  /// How many times [signOut] was called.
  int signOutCalls = 0;

  /// When it is not `null`, [signOut] throws it.
  Object? signOutError;

  /// While it is not completed, [signOut] waits (a Google that is slow).
  Completer<void>? signOutWaits;

  @override
  Future<void> signOut() async {
    signOutCalls++;
    await signOutWaits?.future;
    final error = signOutError;
    if (error != null) throw error;
  }

  @override
  Future<String> signIn() async {
    signInCalls++;
    await signInWaits?.future;
    final error = signInError;
    if (error != null) throw error;
    return token;
  }
}
