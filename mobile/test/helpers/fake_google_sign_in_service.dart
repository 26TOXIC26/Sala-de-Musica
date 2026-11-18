import 'dart:async';

import 'package:app/data/google_sign_in_service.dart';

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

  String token;

  Object? signInError;

  Completer<void>? signInWaits;

  int signInCalls = 0;

  final _tokens = StreamController<String>.broadcast();

  void giveToken(String idToken) => _tokens.add(idToken);

  bool get hasListener => _tokens.hasListener;

  @override
  Stream<String> get tokens => _tokens.stream;

  int signOutCalls = 0;

  Object? signOutError;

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
