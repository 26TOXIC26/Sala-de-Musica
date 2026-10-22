import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_exception.dart';
import 'auth_controller.dart';
import 'auth_repository.dart';
import 'auth_session.dart';
import 'google_sign_in_service.dart';

/// How a log out ended. The login is always cleared on this device.
enum LogOutResult {
  /// The backend cancelled the login too: its refresh token is dead, so nobody
  /// can make a new access token with it.
  done,

  /// The login is cleared here, but the backend could not be told (no network, a
  /// crash...). It still accepts the old refresh token until it is too old (7
  /// days).
  onlyHere,
}

/// What the button *Log out* does (mini phase 2.2): cancel the login on the
/// backend, forget the Google account, and clear the login of the device.
///
/// It does not use `ref`, so a page that is closed while we wait cannot break it
/// (the same design as `SocialLogin`).
///
/// **The user is always logged out here**, even when the backend cannot be told.
/// A person who presses *Log out* must not stay logged in because of a bad
/// network.
class LogOut {
  LogOut({
    required this.repository,
    required this.auth,
    this.google,
    this.googleTimeout = const Duration(seconds: 3),
  });

  final AuthRepository repository;
  final AuthController auth;

  /// The Google sign-in, or `null` when the app has no Google client ID.
  final GoogleSignInService? google;

  /// How long we wait for Google. It is only a courtesy to the user: a Google
  /// that is slow must not keep them on the page.
  final Duration googleTimeout;

  Future<LogOutResult> run() async {
    final session = auth.session;
    var result = LogOutResult.done;
    if (session != null) {
      result = await _cancelOnBackend(session);
    }
    await _forgetGoogle();
    await auth.signOut();
    return result;
  }

  /// Asks the backend to block the refresh token.
  Future<LogOutResult> _cancelOnBackend(AuthSession session) async {
    try {
      await repository.logout(refreshToken: session.refreshToken);
      return LogOutResult.done;
    } catch (error) {
      final problem = ApiException.from(error);

      // The call may have found the access token too old. Then the interceptor
      // renewed the login on the way, and the backend blocked the refresh token
      // that we sent (it blocks the old one as soon as it makes a new one). The
      // new refresh token is the one that must be cancelled.
      final now = auth.session;
      if (now != null && now.refreshToken != session.refreshToken) {
        try {
          await repository.logout(refreshToken: now.refreshToken);
          return LogOutResult.done;
        } catch (_) {
          return LogOutResult.onlyHere;
        }
      }

      // 400: the refresh token was already dead (blocked, or too old), so nobody
      // can use it. 401: the whole login was dead. Both mean: nothing is left to
      // cancel.
      if (problem.kind == ApiErrorKind.invalid ||
          problem.kind == ApiErrorKind.unauthorized) {
        return LogOutResult.done;
      }
      return LogOutResult.onlyHere;
    }
  }

  /// Makes Google forget the account. A problem here is not for the user.
  Future<void> _forgetGoogle() async {
    final service = google;
    if (service == null) return;
    try {
      await service.signOut().timeout(googleTimeout);
    } catch (error) {
      debugPrint('Log out: Google did not sign out ($error).');
    }
  }
}

/// The log out, ready for a page to use (`ref.read(logOutProvider)`).
final logOutProvider = Provider<LogOut>((ref) {
  return LogOut(
    repository: ref.watch(authRepositoryProvider),
    // The notifier is the same object for the whole life of the app, so a page
    // can use it after a wait.
    auth: ref.read(authControllerProvider.notifier),
    google: ref.watch(googleSignInServiceProvider),
  );
});
