import 'package:app/app/router/app_routes.dart';
import 'package:app/app/router/route_guard.dart';
import 'package:app/data/login_status.dart';
import 'package:flutter_test/flutter_test.dart';

// The rules of the router (mini phase 1.14). `routeGuard` is a plain function:
// it gets the status of the login and the address that the user wants, and says
// where to go (`null` means: stay).

/// What the guard says for [address], for a user in the state [status].
String? _guard(LoginStatus status, String address) {
  return routeGuard(status: status, uri: Uri.parse(address));
}

/// The 4 tabs, and the pages that only exist for a user who is signed in.
final _tabs = [
  AppRoutes.home,
  AppRoutes.events,
  AppRoutes.playlists,
  AppRoutes.profile,
  // Not tabs, but pages for a user who is signed in (2.9, 2.11 and 2.16).
  AppRoutes.editProfile,
  AppRoutes.friends,
  AppRoutes.otherProfileOf('f6b3ed2d-f61d-49e6-876f-12e40ce11556'),
  // Now Playing (3.6): only for a user who is signed in.
  AppRoutes.player,
  // The editor of a playlist (5.8): a page of the Playlists tab.
  AppRoutes.playlistEditorFor('bc1cc07a-3f31-418b-8019-ea0094138a6c'),
];

/// The pages for a user who is not signed in.
const _signedOutPages = [
  AppRoutes.welcome,
  AppRoutes.login,
  AppRoutes.register,
  AppRoutes.verifyEmail,
  AppRoutes.forgotPassword,
  AppRoutes.resetPassword,
  AppRoutes.passwordUpdated,
];

/// The pages that anybody may open.
const _openPages = [AppRoutes.settings, AppRoutes.styleGuide];

void main() {
  group('while the app checks the login', () {
    test('every address waits on the splash page, and is remembered', () {
      expect(_guard(LoginStatus.checking, '/events'), '/?from=%2Fevents');
      expect(_guard(LoginStatus.checking, '/login'), '/?from=%2Flogin');
    });

    test('the query of the address is remembered too', () {
      expect(
        _guard(LoginStatus.checking, '/verify-email?email=maya%40studio.cc'),
        '/?from=%2Fverify-email%3Femail%3Dmaya%2540studio.cc',
      );
    });

    test('the splash page stays where it is', () {
      expect(_guard(LoginStatus.checking, '/'), isNull);
      expect(_guard(LoginStatus.checking, '/?from=%2Fevents'), isNull);
    });
  });

  group('a user who is signed out', () {
    test('can open the pages for a user who is not signed in', () {
      for (final page in _signedOutPages) {
        expect(_guard(LoginStatus.signedOut, page), isNull, reason: page);
      }
    });

    test('can open Settings (the server address) and the style guide', () {
      for (final page in _openPages) {
        expect(_guard(LoginStatus.signedOut, page), isNull, reason: page);
      }
    });

    test('cannot open the tabs: they go to Welcome', () {
      for (final tab in _tabs) {
        expect(_guard(LoginStatus.signedOut, tab), AppRoutes.welcome);
      }
    });

    test('an address that nobody knows goes to Welcome', () {
      expect(_guard(LoginStatus.signedOut, '/nowhere'), AppRoutes.welcome);
      expect(_guard(LoginStatus.signedOut, '/events/42'), AppRoutes.welcome);
    });

    test('the query of an address does not change the answer', () {
      expect(
        _guard(LoginStatus.signedOut, '/verify-email?email=maya%40studio.cc'),
        isNull,
      );
      expect(_guard(LoginStatus.signedOut, '/home?x=1'), AppRoutes.welcome);
    });
  });

  group('a user who is signed in', () {
    test('can open the tabs and anything else', () {
      for (final page in [..._tabs, '/events/42', '/profile/edit']) {
        expect(_guard(LoginStatus.signedIn, page), isNull, reason: page);
      }
    });

    test('can open Settings and the style guide', () {
      for (final page in _openPages) {
        expect(_guard(LoginStatus.signedIn, page), isNull, reason: page);
      }
    });

    test('is sent Home from the pages for a user who is not signed in', () {
      for (final page in _signedOutPages) {
        expect(_guard(LoginStatus.signedIn, page), AppRoutes.home);
      }
      expect(
        _guard(LoginStatus.signedIn, '/verify-email?email=maya%40studio.cc'),
        AppRoutes.home,
      );
    });
  });

  group('the splash page, when the check is over', () {
    test('a user who is signed in goes Home', () {
      expect(_guard(LoginStatus.signedIn, '/'), AppRoutes.home);
    });

    test('a user who is signed out goes to Welcome', () {
      expect(_guard(LoginStatus.signedOut, '/'), AppRoutes.welcome);
    });

    test('a user who is signed in goes where they wanted to go', () {
      expect(_guard(LoginStatus.signedIn, '/?from=%2Fevents'), '/events');
      expect(_guard(LoginStatus.signedIn, '/?from=%2Fsettings'), '/settings');
    });

    test('the query of the wanted address is kept', () {
      expect(
        _guard(
          LoginStatus.signedOut,
          '/?from=%2Fverify-email%3Femail%3Dmaya%2540studio.cc',
        ),
        '/verify-email?email=maya%40studio.cc',
      );
    });

    test('the rules still apply to the wanted address', () {
      // A signed-out user wanted a tab: Welcome.
      expect(_guard(LoginStatus.signedOut, '/?from=%2Fevents'), '/welcome');
      // A signed-in user wanted Log in: Home.
      expect(_guard(LoginStatus.signedIn, '/?from=%2Flogin'), AppRoutes.home);
    });

    test('a wanted address that is not an address of the app is ignored', () {
      for (final from in [
        'https://evil.example/home',
        '//evil.example/home',
        'events', // no / at the start
        '', // nothing
        'javascript:alert(1)',
      ]) {
        final splash = Uri(path: '/', queryParameters: {'from': from});
        expect(
          routeGuard(status: LoginStatus.signedIn, uri: splash),
          AppRoutes.home,
          reason: from,
        );
      }
    });

    test('a wanted address that is the splash page does not loop', () {
      expect(_guard(LoginStatus.signedIn, '/?from=%2F'), AppRoutes.home);
      expect(
        _guard(LoginStatus.signedIn, '/?from=%2F%3Ffrom%3D%252F'),
        AppRoutes.home,
      );
    });
  });

  group('the splash address', () {
    test('AppRoutes.splashFor writes the wanted address in `from`', () {
      expect(AppRoutes.splashFor('/events'), '/?from=%2Fevents');
    });
  });

  group("the server did not answer at the start (6.5)", () {
    test("every page of the app goes to Can't reach the server, with the wanted address", () {
      for (final page in [..._tabs, ..._signedOutPages]) {
        expect(
          _guard(LoginStatus.unreachable, page),
          AppRoutes.cantReachServerFor(page),
          reason: page,
        );
      }
    });

    test('the page itself and the open pages (Settings) stay', () {
      expect(
        _guard(LoginStatus.unreachable, AppRoutes.cantReachServer),
        isNull,
      );
      expect(
        _guard(
          LoginStatus.unreachable,
          AppRoutes.cantReachServerFor('/events'),
        ),
        isNull,
      );
      for (final page in _openPages) {
        expect(_guard(LoginStatus.unreachable, page), isNull, reason: page);
      }
    });

    test(
      'from the splash page: the address that the user wanted, else Home',
      () {
        expect(
          _guard(LoginStatus.unreachable, AppRoutes.splashFor('/events')),
          AppRoutes.cantReachServerFor('/events'),
        );
        expect(
          _guard(LoginStatus.unreachable, AppRoutes.splash),
          AppRoutes.cantReachServerFor(AppRoutes.home),
        );
        // An address of another site is not kept.
        expect(
          _guard(LoginStatus.unreachable, '/?from=%2F%2Fevil.com'),
          AppRoutes.cantReachServerFor(AppRoutes.home),
        );
      },
    );

    test('the server answers: the page sends the user on to the address they wanted', () {
      expect(
        _guard(LoginStatus.signedIn, AppRoutes.cantReachServerFor('/events')),
        '/events',
      );
      expect(
        _guard(LoginStatus.signedIn, AppRoutes.cantReachServer),
        AppRoutes.home,
      );
      // The rules still apply to that address.
      expect(
        _guard(
          LoginStatus.signedIn,
          AppRoutes.cantReachServerFor(AppRoutes.login),
        ),
        AppRoutes.home,
      );
      expect(
        _guard(LoginStatus.signedIn, '/cant-reach-server?from=%2F%2Fevil.com'),
        AppRoutes.home,
      );
    });

    test('the login was refused meanwhile: Welcome', () {
      expect(
        _guard(LoginStatus.signedOut, AppRoutes.cantReachServerFor('/events')),
        AppRoutes.welcome,
      );
    });

    test('while the app checks (the first time): the splash page', () {
      expect(
        _guard(LoginStatus.checking, AppRoutes.cantReachServer),
        AppRoutes.splashFor(AppRoutes.cantReachServer),
      );
    });

    test(
      'AppRoutes.cantReachServerFor writes the wanted address in `from`',
      () {
        expect(
          AppRoutes.cantReachServerFor('/events'),
          '/cant-reach-server?from=%2Fevents',
        );
      },
    );
  });
}
