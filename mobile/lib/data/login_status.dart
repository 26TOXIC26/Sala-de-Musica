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

  /// The user has a login, and the backend answered the check (or the user logged
  /// in after the start).
  signedIn,

  /// The user has a saved login, but the backend could not be reached at the start
  /// (no answer: the server is off, the address is wrong, or there is no network).
  /// The page *Can't reach the server* shows; *Try again* checks again (mini phase
  /// 6.5).
  unreachable,

  /// The user has no login (there was none, the backend refused it, or the user
  /// logged out).
  signedOut,
}

/// The check of the saved login. It runs **once**, when the app starts.
///
/// - No saved login: nothing to check, it is done at once.
/// - A saved login: `GET auth/me/`. An old access token is renewed on the way
///   (mini phase 1.13). If the backend still says 401, the login is dead, so we
///   sign out. If the backend **cannot be reached** (no answer, or too slow), we keep
///   the login and the answer is `false`: the page *Can't reach the server* shows,
///   and its *Try again* runs the check again (`ref.invalidate`). Any other answer
///   (a crash of the server is an answer) keeps the login and the app goes on.
///
/// It gives `true` when the app can go on, and never fails (every problem is caught
/// here), so the app always starts.
final loginCheckProvider = FutureProvider<bool>((ref) async {
  // `read`, and not `watch`: a later log in or log out must not run the check
  // again.
  final login = await ref.read(authControllerProvider.future);
  if (login == null) return true;

  try {
    await ref.read(authRepositoryProvider).checkLogin();
  } catch (error) {
    final problem = ApiException.from(error);
    if (problem.kind == ApiErrorKind.unauthorized) {
      // The refresh did not help (for example the account was removed). When
      // the refresh token was refused, the interceptor signed out already:
      // signing out twice is fine.
      await ref.read(authControllerProvider.notifier).signOut();
    } else if (problem.kind == ApiErrorKind.noNetwork ||
        problem.kind == ApiErrorKind.timeout) {
      debugPrint('Login check: no answer (${problem.kind.name}). Login kept.');
      return false;
    } else {
      debugPrint('Login check: not made (${problem.kind.name}). Login kept.');
    }
  }
  return true;
});

/// The user pressed *Continue offline* on the page *Can't reach the server* (bonus VI.4): the app
/// opens with what the phone saved (the playlists and the events), and the changes wait for the
/// server (`OfflineSync`). It only makes sense when a saved copy exists, so the page offers the
/// button only then.
class ContinueOffline extends Notifier<bool> {
  @override
  bool build() => false;

  void choose() => state = true;
}

final continueOfflineProvider = NotifierProvider<ContinueOffline, bool>(
  ContinueOffline.new,
);

/// The status of the login, for the router: [LoginStatus.checking] until the
/// saved login is read and checked, then [LoginStatus.signedIn],
/// [LoginStatus.unreachable] or [LoginStatus.signedOut]. It changes when the user
/// logs in or out. While *Try again* checks again, it stays
/// [LoginStatus.unreachable] (the page stays, its button waits). After *Continue offline* it
/// is [LoginStatus.signedIn] even though the check found no server.
final loginStatusProvider = Provider<LoginStatus>((ref) {
  final login = ref.watch(authControllerProvider);
  // Always watch the check, even when there is no login: this is what starts
  // it, at the very beginning.
  final check = ref.watch(loginCheckProvider);

  // Still reading the saved login from the phone.
  if (!login.hasValue) return LoginStatus.checking;
  // No login. We do not wait for the check: it has nothing to do.
  if (login.value == null) return LoginStatus.signedOut;
  // A login, and the backend has not answered yet (the first time).
  if (!check.hasValue) return LoginStatus.checking;
  // The server did not answer, but the user chose to work offline.
  final offline = ref.watch(continueOfflineProvider);
  return check.value! || offline
      ? LoginStatus.signedIn
      : LoginStatus.unreachable;
});
