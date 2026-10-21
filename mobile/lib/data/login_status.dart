import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_exception.dart';
import 'auth_controller.dart';
import 'auth_repository.dart';

/// What the app knows about the login of the user. The router reads it to decide
/// which pages the user may open (see `routeGuard`).
enum LoginStatus {
  /// The app does not know yet. It reads the saved login, and then asks the
  /// backend if that login still works. The splash page shows meanwhile.
  checking,

  /// The user has a login. (It is also the answer when the phone is offline at
  /// the start: we could not check, so we trust the saved login.)
  signedIn,

  /// The user has no login (there was none, the backend refused it, or the user
  /// logged out).
  signedOut,
}

/// The check of the saved login. It runs **once**, when the app starts.
///
/// - No saved login: nothing to check, it is done at once.
/// - A saved login: `GET auth/me/`. An old access token is renewed on the way
///   (mini phase 1.13). If the backend still says 401, the login is dead, so we
///   sign out. If the backend cannot be reached (no network, a crash, too slow),
///   we **keep** the login: the user may only be offline, and the next call
///   will tell.
///
/// It never fails (every problem is caught here), so the app always starts.
final loginCheckProvider = FutureProvider<void>((ref) async {
  // `read`, and not `watch`: a later log in or log out must not run the check
  // again.
  final login = await ref.read(authControllerProvider.future);
  if (login == null) return;

  try {
    await ref.read(authRepositoryProvider).checkLogin();
  } catch (error) {
    final problem = ApiException.from(error);
    if (problem.kind == ApiErrorKind.unauthorized) {
      // The refresh did not help (for example the account was removed). When
      // the refresh token was refused, the interceptor signed out already:
      // signing out twice is fine.
      await ref.read(authControllerProvider.notifier).signOut();
    } else {
      debugPrint('Login check: not made (${problem.kind.name}). Login kept.');
    }
  }
});

/// The status of the login, for the router: [LoginStatus.checking] until the
/// saved login is read and checked, then [LoginStatus.signedIn] or
/// [LoginStatus.signedOut]. It changes when the user logs in or out.
final loginStatusProvider = Provider<LoginStatus>((ref) {
  final login = ref.watch(authControllerProvider);
  // Always watch the check, even when there is no login: this is what starts
  // it, at the very beginning.
  final check = ref.watch(loginCheckProvider);

  // Still reading the saved login from the phone.
  if (!login.hasValue) return LoginStatus.checking;
  // No login. We do not wait for the check: it has nothing to do.
  if (login.value == null) return LoginStatus.signedOut;
  // A login, and the backend has not answered yet.
  if (check.isLoading) return LoginStatus.checking;
  return LoginStatus.signedIn;
});
