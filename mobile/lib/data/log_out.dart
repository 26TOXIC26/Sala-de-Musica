import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_exception.dart';
import 'auth_controller.dart';
import 'auth_repository.dart';
import 'auth_session.dart';
import 'google_sign_in_service.dart';

enum LogOutResult { done, onlyHere }

class LogOut {
  LogOut({
    required this.repository,
    required this.auth,
    this.google,
    this.googleTimeout = const Duration(seconds: 3),
  });

  final AuthRepository repository;
  final AuthController auth;

  final GoogleSignInService? google;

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

  Future<LogOutResult> _cancelOnBackend(AuthSession session) async {
    try {
      await repository.logout(refreshToken: session.refreshToken);
      return LogOutResult.done;
    } catch (error) {
      final problem = ApiException.from(error);

      final now = auth.session;
      if (now != null && now.refreshToken != session.refreshToken) {
        try {
          await repository.logout(refreshToken: now.refreshToken);
          return LogOutResult.done;
        } catch (_) {
          return LogOutResult.onlyHere;
        }
      }

      if (problem.kind == ApiErrorKind.invalid ||
          problem.kind == ApiErrorKind.unauthorized) {
        return LogOutResult.done;
      }
      return LogOutResult.onlyHere;
    }
  }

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

final logOutProvider = Provider<LogOut>((ref) {
  return LogOut(
    repository: ref.watch(authRepositoryProvider),
    auth: ref.read(authControllerProvider.notifier),
    google: ref.watch(googleSignInServiceProvider),
  );
});
