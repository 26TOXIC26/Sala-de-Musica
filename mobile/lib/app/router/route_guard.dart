import '../../data/login_status.dart';
import 'app_routes.dart';

/// The pages for a user who is not signed in. A user who **is** signed in has
/// no reason to see them, so they are sent Home.
const List<String> _signedOutPages = [
  AppRoutes.welcome,
  AppRoutes.login,
  AppRoutes.register,
  AppRoutes.verifyEmail,
  AppRoutes.forgotPassword,
  AppRoutes.resetPassword,
  AppRoutes.passwordUpdated,
];

/// The pages that anybody may open, signed in or not.
///
/// Settings is here on purpose: it holds the **server address**, and a user
/// must be able to change it *before* they can log in (a real phone has to use
/// the IP address of the computer, see `defaultServerAddress`). The style guide
/// is a tool for us, the developers.
const List<String> _openPages = [AppRoutes.settings, AppRoutes.styleGuide];

/// The rules of the router: may the user open [uri] now? Gives `null` when the
/// answer is yes, or the address to go to instead.
///
/// - **While the app checks the login** ([LoginStatus.checking]) everybody waits
///   on the splash page. The address that the user wanted is written in it
///   (`/?from=%2Fevents`), so we can go there when the check is over.
/// - **When the check is over** the splash page sends the user on: to the
///   address in `from` (a reload of the browser on `/events`, for example), or
///   to Home. The rules below still apply to that address.
/// - **A user whose server did not answer** ([LoginStatus.unreachable]) sees the
///   page *Can't reach the server* (with the address that they wanted in `from`),
///   and may open the [_openPages] (Settings, to change the server address).
/// - **When the server answers again** that page sends the user on, like the
///   splash page.
/// - **A user who is signed out** can open the pages of [_signedOutPages] and
///   the [_openPages]. Every other address (the 4 tabs, and any address that we
///   do not know) goes to Welcome.
/// - **A user who is signed in** can open everything, except the pages of
///   [_signedOutPages]: they go Home.
///
/// This is a plain function (no widget, no provider), so a test can try every
/// case in a few lines.
String? routeGuard({required LoginStatus status, required Uri uri}) {
  final path = uri.path;

  if (status == LoginStatus.checking) {
    return path == AppRoutes.splash
        ? null
        : AppRoutes.splashFor(uri.toString());
  }

  if (status == LoginStatus.unreachable) {
    if (path == AppRoutes.cantReachServer || _openPages.contains(path)) {
      return null;
    }
    final wanted = path == AppRoutes.splash
        ? _wantedAddress(uri) ?? AppRoutes.home
        : uri.toString();
    return AppRoutes.cantReachServerFor(wanted);
  }

  if (path == AppRoutes.splash || path == AppRoutes.cantReachServer) {
    final wanted = _wantedAddress(uri) ?? AppRoutes.home;
    return routeGuard(status: status, uri: Uri.parse(wanted)) ?? wanted;
  }

  if (_openPages.contains(path)) return null;

  if (status == LoginStatus.signedIn) {
    return _signedOutPages.contains(path) ? AppRoutes.home : null;
  }
  return _signedOutPages.contains(path) ? null : AppRoutes.welcome;
}

/// The address in the `from` of the splash page, or `null` when there is none
/// or when it is not an address of this app.
///
/// An address of the app starts with one `/`. A text that starts another way
/// (`https://evil.example`, `//host/path`, `events`) is thrown away, so the
/// splash page can never send the user to another site.
String? _wantedAddress(Uri splash) {
  final from = splash.queryParameters['from'];
  if (from == null || !from.startsWith('/') || from.startsWith('//')) {
    return null;
  }
  return from;
}
