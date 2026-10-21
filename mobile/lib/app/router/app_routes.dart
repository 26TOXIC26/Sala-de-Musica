/// The addresses of the app.
///
/// An address is the part of a web link after the name of the site. In
/// `localhost:5000/events` the address is `/events`. We write each address once,
/// here, so nobody makes a typo in a page.
class AppRoutes {
  // This class only holds names, so nobody should make an object of it.
  AppRoutes._();

  // The 4 tabs of the bottom bar.
  static const String home = '/home';
  static const String events = '/events';
  static const String playlists = '/playlists';
  static const String profile = '/profile';

  /// The Settings page. It is not a tab: it covers the whole screen.
  static const String settings = '/settings';

  /// The Register page (make a new account). Not a tab, like Settings.
  static const String register = '/register';

  /// The Log in page. Not a tab either.
  static const String login = '/login';

  /// The Verify email page: the user types the code from the email.
  static const String verifyEmail = '/verify-email';

  /// The address of the Verify email page for [email].
  ///
  /// The email is written in the address (`/verify-email?email=maya%40studio.cc`),
  /// so the page still knows it after a reload of the browser.
  static String verifyEmailFor(String email) {
    return Uri(path: verifyEmail, queryParameters: {'email': email}).toString();
  }

  /// The style guide, for us (the developers). It does not exist in the release app.
  static const String styleGuide = '/dev';
}
