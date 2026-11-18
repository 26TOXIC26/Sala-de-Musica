class AppRoutes {
  AppRoutes._();

  static const String splash = '/';

  static String splashFor(String from) {
    return Uri(path: splash, queryParameters: {'from': from}).toString();
  }

  static const String cantReachServer = '/cant-reach-server';

  static String cantReachServerFor(String from) {
    return Uri(
      path: cantReachServer,
      queryParameters: {'from': from},
    ).toString();
  }

  static const String welcome = '/welcome';

  static const String home = '/home';
  static const String events = '/events';
  static const String playlists = '/playlists';
  static const String profile = '/profile';

  static const String createRoom = '/events/create';

  static const String createRoomReview = '/events/create/review';

  static const String editProfile = '/profile/edit';

  static const String friends = '/profile/friends';

  static const String devices = '/profile/devices';

  static const String otherProfile = '/profile/:userId';

  static String otherProfileOf(String userId) {
    return '/profile/${Uri.encodeComponent(userId)}';
  }

  static const String player = '/player';

  static const String eventRoom = '/events/:eventId';

  static String eventRoomFor(String eventId) => '/events/$eventId';

  static const String playlistEditor = '/playlists/:playlistId';

  static String playlistEditorFor(String playlistId) {
    return '/playlists/${Uri.encodeComponent(playlistId)}';
  }

  static const String playlistMembers = '/playlists/:playlistId/members';

  static String playlistMembersFor(String playlistId) {
    return '/playlists/${Uri.encodeComponent(playlistId)}/members';
  }

  static const String settings = '/settings';

  static const String register = '/register';

  static const String login = '/login';

  static const String verifyEmail = '/verify-email';

  static const String forgotPassword = '/forgot-password';

  static const String resetPassword = '/reset-password';

  static const String passwordUpdated = '/password-updated';

  static String verifyEmailFor(String email) {
    return Uri(path: verifyEmail, queryParameters: {'email': email}).toString();
  }
}
