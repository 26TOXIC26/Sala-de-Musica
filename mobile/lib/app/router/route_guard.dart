import '../../data/login_status.dart';
import 'app_routes.dart';

const List<String> _signedOutPages = [
  AppRoutes.welcome,
  AppRoutes.login,
  AppRoutes.register,
  AppRoutes.verifyEmail,
  AppRoutes.forgotPassword,
  AppRoutes.resetPassword,
  AppRoutes.passwordUpdated,
];

const List<String> _openPages = [AppRoutes.settings];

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

String? _wantedAddress(Uri splash) {
  final from = splash.queryParameters['from'];
  if (from == null || !from.startsWith('/') || from.startsWith('//')) {
    return null;
  }
  return from;
}
