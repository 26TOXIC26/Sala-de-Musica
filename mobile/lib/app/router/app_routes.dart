/// The addresses of the app.
///
/// An address is the part of a web link after the name of the site. In
/// `localhost:5000/events` the address is `/events`. We write each address once,
/// here, so nobody makes a typo in a page.
class AppRoutes {
  // This class only holds names, so nobody should make an object of it.
  AppRoutes._();

  /// The first page, the plain address `/`. It shows the logo while the app
  /// checks that the saved login still works. It is never a place to stay: the
  /// router sends the user away as soon as the answer is known.
  static const String splash = '/';

  /// The address of the splash page for a user who wanted to open [from] (for
  /// example `/events`): `/?from=%2Fevents`. When the check is over, the router
  /// sends the user on to [from] (if the rules allow it).
  static String splashFor(String from) {
    return Uri(path: splash, queryParameters: {'from': from}).toString();
  }

  /// The page *Can't reach the server*: a user with a saved login lands here when
  /// the backend did not answer at the start (mini phase 6.5). Like the splash page,
  /// it keeps the address that the user wanted in `from`.
  static const String cantReachServer = '/cant-reach-server';

  /// The address of [cantReachServer] for a user who wanted to open [from].
  static String cantReachServerFor(String from) {
    return Uri(
      path: cantReachServer,
      queryParameters: {'from': from},
    ).toString();
  }

  /// The Welcome page: where a user who is not signed in lands. (The real page
  /// comes in mini phase 1.17; until then it is a small placeholder.)
  static const String welcome = '/welcome';

  // The 4 tabs of the bottom bar.
  static const String home = '/home';
  static const String events = '/events';
  static const String playlists = '/playlists';
  static const String profile = '/profile';

  /// The Create Room page (step 1 of 2): the title, the description, the time and
  /// the place, and the voting rules of a new event. Not a tab: it covers the whole
  /// screen (and the bottom bar), and comes up from the bottom like Now Playing.
  static const String createRoom = '/events/create';

  /// The review page of Create Room (step 2 of 2): the summary of the room, with *Edit*
  /// and *Launch*. Not a tab either. Its real page comes in mini phase 4.11; until then
  /// it is a small placeholder.
  static const String createRoomReview = '/events/create/review';

  /// The Edit profile page: change the name, the picture, the 3 texts and the
  /// genres. Not a tab: it covers the whole screen (and the bottom bar).
  static const String editProfile = '/profile/edit';

  /// The Friends page: the friends, the requests and the search for people. Not a
  /// tab: it covers the whole screen (and the bottom bar).
  static const String friends = '/profile/friends';

  /// The devices page: the copies of the app where the user is logged in, and the
  /// friends who control their music (mini phase 7.3). Not a tab.
  static const String devices = '/profile/devices';

  /// The page of another user (`/profile/<id>`): the public information, and the
  /// friends-only text when the two are friends. Declared **after** the three fixed
  /// addresses above, so `edit`, `friends` and `devices` are never read as an id.
  static const String otherProfile = '/profile/:userId';

  /// The address of the page of the user [userId].
  static String otherProfileOf(String userId) {
    return '/profile/${Uri.encodeComponent(userId)}';
  }

  /// The Now Playing page: the song that plays, full screen. Not a tab: it covers the
  /// whole screen (and the bottom bar). The mini player opens it.
  static const String player = '/player';

  /// The live room of one event (`/events/<id>`): the song that plays, the queue and
  /// the votes. Not a tab. It comes after the fixed addresses `/events/create` and
  /// `/events/create/review`, which win over it.
  static const String eventRoom = '/events/:eventId';

  /// The address of the live room of the event [eventId].
  static String eventRoomFor(String eventId) => '/events/$eventId';

  /// The editor of one playlist (`/playlists/<id>`): the header card, the queue order with
  /// its drag handles, and the buttons *Collaborator Settings* and *Add Track*. It is a
  /// page **inside** the Playlists tab: the bottom bar and the mini player stay, and
  /// *Playlists* stays the open tab.
  static const String playlistEditor = '/playlists/:playlistId';

  /// The address of the editor of the playlist [playlistId].
  static String playlistEditorFor(String playlistId) {
    return '/playlists/${Uri.encodeComponent(playlistId)}';
  }

  /// The Members page of one playlist (`/playlists/<id>/members`): who is in it, with which
  /// role. It is outside of the tabs (no bottom bar).
  static const String playlistMembers = '/playlists/:playlistId/members';

  /// The address of the Members page of the playlist with this id.
  static String playlistMembersFor(String playlistId) {
    return '/playlists/${Uri.encodeComponent(playlistId)}/members';
  }

  /// The Settings page. It is not a tab: it covers the whole screen.
  static const String settings = '/settings';

  /// The Register page (make a new account). Not a tab, like Settings.
  static const String register = '/register';

  /// The Log in page. Not a tab either.
  static const String login = '/login';

  /// The Verify email page: it waits for the user to open the link of the email.
  static const String verifyEmail = '/verify-email';

  /// The Forgot password page: the user asks for an email with a reset code.
  static const String forgotPassword = '/forgot-password';

  /// The Reset password page: the user writes the code from the email and a new
  /// password.
  static const String resetPassword = '/reset-password';

  /// The page that says the password was changed. It comes after Reset
  /// password.
  static const String passwordUpdated = '/password-updated';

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
