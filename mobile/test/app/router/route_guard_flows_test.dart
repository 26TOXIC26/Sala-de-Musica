import 'dart:async';

import 'package:app/app/music_room_app.dart';
import 'package:app/app/router/app_routes.dart';
import 'package:app/core/api/api_client.dart';
import 'package:app/data/auth_controller.dart';
import 'package:app/data/auth_session.dart';
import 'package:app/features/auth/forgot_password_page.dart';
import 'package:app/features/auth/login_page.dart';
import 'package:app/features/auth/password_updated_page.dart';
import 'package:app/features/auth/register_page.dart';
import 'package:app/features/auth/reset_password_page.dart';
import 'package:app/features/auth/verify_email_page.dart';
import 'package:app/features/home/home_page.dart';
import 'package:app/features/offline/cant_reach_server_page.dart';
import 'package:app/features/playlists/playlists_page.dart';
import 'package:app/features/settings/settings_page.dart';
import 'package:app/features/splash/splash_page.dart';
import 'package:app/features/welcome/welcome_page.dart';
import 'package:app/shared/widgets/app_bottom_bar.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/fake_http_adapter.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/memory_token_store.dart';
import '../../helpers/pump_app.dart';

// The rules of the router at work, in the whole app (mini phase 1.14): who may
// open which page, the splash page while the saved login is checked, and what
// happens when the login changes. The rules alone are tried in
// `route_guard_test.dart`.

/// The address that the app shows now, for example `/events`.
String _address(GoRouter router) {
  return router.routeInformationProvider.value.uri.toString();
}

/// The container of the running app: it holds the login.
ProviderContainer _container(WidgetTester tester) {
  return ProviderScope.containerOf(
    tester.element(find.byType(MusicRoomApp)),
    listen: false,
  );
}

void main() {
  // Welcome is the page that a user who is not signed in lands on, and it has long
  // texts: use the real fonts so that nothing overflows.
  setUpAll(loadAppFonts);

  group('a user who is signed out', () {
    testWidgets('starts on Welcome, and never sees the splash page', (
      tester,
    ) async {
      final adapter = FakeHttpAdapter.down();
      final router = await pumpApp(
        tester,
        location: AppRoutes.splash,
        signedIn: false,
        adapter: adapter,
      );

      expect(find.byType(WelcomePage), findsOneWidget);
      expect(find.byType(SplashPage), findsNothing);
      expect(_address(router), AppRoutes.welcome);
      // There is no login to check, so the backend is not asked.
      expect(adapter.requests, isEmpty);
    });

    testWidgets('cannot open Home: the address is Welcome', (tester) async {
      final router = await pumpApp(
        tester,
        location: AppRoutes.home,
        signedIn: false,
      );

      expect(find.byType(WelcomePage), findsOneWidget);
      expect(find.byType(HomePage), findsNothing);
      expect(find.byType(AppBottomBar), findsNothing);
      expect(_address(router), AppRoutes.welcome);
    });

    testWidgets('cannot open any tab, or an address that nobody knows', (
      tester,
    ) async {
      final router = await pumpApp(
        tester,
        location: AppRoutes.welcome,
        signedIn: false,
      );

      for (final address in [
        AppRoutes.events,
        AppRoutes.playlists,
        AppRoutes.profile,
        '/nowhere',
      ]) {
        router.go(address);
        await tester.pumpAndSettle();

        expect(find.byType(WelcomePage), findsOneWidget, reason: address);
        expect(_address(router), AppRoutes.welcome, reason: address);
      }
    });

    testWidgets('can open the pages of the account, and Settings', (
      tester,
    ) async {
      final router = await pumpApp(
        tester,
        location: AppRoutes.welcome,
        signedIn: false,
      );

      final pages = <String, Type>{
        AppRoutes.login: LoginPage,
        AppRoutes.register: RegisterPage,
        AppRoutes.verifyEmailFor('maya@studio.cc'): VerifyEmailPage,
        AppRoutes.forgotPassword: ForgotPasswordPage,
        AppRoutes.resetPassword: ResetPasswordPage,
        AppRoutes.passwordUpdated: PasswordUpdatedPage,
        // Settings holds the server address: a user needs it before they can
        // log in.
        AppRoutes.settings: SettingsPage,
      };
      for (final page in pages.entries) {
        router.go(page.key);
        // The Verify email page has a countdown that never stops.
        await tester.pump(const Duration(seconds: 1));

        expect(find.byType(page.value), findsOneWidget, reason: page.key);
        expect(_address(router), page.key);
      }
    });

    testWidgets('keeps the address when the app starts on a page that is open '
        'to them (a reload of the browser)', (tester) async {
      final router = await pumpApp(
        tester,
        location: AppRoutes.verifyEmailFor('maya@studio.cc'),
        signedIn: false,
        settle: false,
      );

      expect(find.byType(VerifyEmailPage), findsOneWidget);
      expect(_address(router), '/verify-email?email=maya%40studio.cc');
    });
  });

  group('a user who is signed in', () {
    testWidgets('is sent Home from every page of the account (Welcome, Log in, '
        'Register, Verify, Forgot, Reset, Password updated)', (tester) async {
      final router = await pumpApp(tester, location: AppRoutes.home);

      for (final address in [
        AppRoutes.welcome,
        AppRoutes.login,
        AppRoutes.register,
        AppRoutes.verifyEmailFor('maya@studio.cc'),
        AppRoutes.forgotPassword,
        AppRoutes.resetPassword,
        AppRoutes.passwordUpdated,
      ]) {
        router.go(address);
        await tester.pumpAndSettle();

        expect(find.byType(HomePage), findsOneWidget, reason: address);
        expect(_address(router), AppRoutes.home, reason: address);
      }
    });

    testWidgets('can still open Settings', (tester) async {
      final router = await pumpApp(
        tester,
        location: AppRoutes.settings,
        signedIn: true,
      );

      expect(find.byType(SettingsPage), findsOneWidget);
      expect(_address(router), AppRoutes.settings);
    });

    testWidgets('a start on / checks the login, and opens Home', (
      tester,
    ) async {
      final adapter = FakeHttpAdapter.answers(200, '{"id": "a3b3"}');
      final router = await pumpApp(
        tester,
        location: AppRoutes.splash,
        signedIn: true,
        adapter: adapter,
      );

      expect(find.byType(HomePage), findsOneWidget);
      expect(find.byType(SplashPage), findsNothing);
      expect(_address(router), AppRoutes.home);

      // One check of the login, with the token of the saved login (since 6.1 the Home
      // page asks for the profile too).
      final request = adapter.requests
          .where((request) => request.path == 'auth/me/')
          .single;
      expect(request.method, 'GET');
      expect(request.path, 'auth/me/');
      expect(request.headers['Authorization'], 'Bearer test-access-token');
    });

    testWidgets('a start on another address opens that page, not Home (a '
        'reload of the browser)', (tester) async {
      final adapter = FakeHttpAdapter.answers(200, '{"id": "a3b3"}');
      final router = await pumpApp(
        tester,
        location: AppRoutes.playlists,
        signedIn: true,
        adapter: adapter,
      );

      expect(find.byType(PlaylistsPage), findsOneWidget);
      expect(_address(router), AppRoutes.playlists);
      // The login was checked first, here too; then the page asks for the playlists, and
      // the header for the picture of the user.
      expect(adapter.requests.map((request) => request.path), [
        'auth/me/',
        'playlists/',
        'users/me/',
      ]);
    });

    testWidgets('sees the splash page while the backend has not answered', (
      tester,
    ) async {
      final answer = Completer<ResponseBody>();
      // The first call (the login check) waits; the picture of the user in the header
      // is answered at once.
      final adapter = FakeHttpAdapter(
        (options) => options.path == 'auth/me/'
            ? answer.future
            : Future.value(jsonAnswer('{"id": "a3b3"}', 200)),
      );
      final router = await pumpApp(
        tester,
        location: AppRoutes.playlists,
        signedIn: true,
        adapter: adapter,
        settle: false,
        settleTime: const Duration(milliseconds: 500),
      );

      // The page that the user asked for is not shown, and not forgotten.
      expect(find.byType(SplashPage), findsOneWidget);
      expect(find.byType(PlaylistsPage), findsNothing);
      expect(find.byType(AppBottomBar), findsNothing);
      expect(_address(router), '/?from=%2Fplaylists');

      answer.complete(jsonAnswer('{"id": "a3b3"}', 200));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(SplashPage), findsNothing);
      expect(find.byType(PlaylistsPage), findsOneWidget);
      expect(_address(router), AppRoutes.playlists);
    });

    testWidgets(
      "a phone with no network keeps the login and lands on Can't reach the "
      'server (6.5)',
      (tester) async {
        final store = MemoryTokenStore(fakeLogin);
        final router = await pumpApp(
          tester,
          location: AppRoutes.splash,
          tokenStore: store,
          adapter: FakeHttpAdapter.down(),
        );

        expect(find.byType(CantReachServerPage), findsOneWidget);
        expect(find.byType(HomePage), findsNothing);
        // It keeps the page that the user wanted, for when the server answers.
        expect(_address(router), AppRoutes.cantReachServerFor(AppRoutes.home));
        expect(store.session, fakeLogin);
        expect(store.clears, 0);
      },
    );

    testWidgets('an old access token is renewed on the way, and the user '
        'opens Home', (tester) async {
      final backend = FakeAuthBackend()..validAccess = 'access-0';
      final store = MemoryTokenStore(
        const AuthSession(accessToken: 'access-1', refreshToken: 'refresh-1'),
      );
      final router = await pumpApp(
        tester,
        location: AppRoutes.splash,
        tokenStore: store,
        adapter: backend.adapter,
      );

      expect(find.byType(HomePage), findsOneWidget);
      expect(_address(router), AppRoutes.home);
      expect(backend.refreshCalls, 1);
      expect(
        store.session,
        const AuthSession(accessToken: 'access-2', refreshToken: 'refresh-2'),
      );
    });

    testWidgets('a login that the backend refuses sends the user to Welcome, '
        'and is forgotten', (tester) async {
      // Every answer is 401, the refresh too: the login is dead.
      final store = MemoryTokenStore(fakeLogin);
      final router = await pumpApp(
        tester,
        location: AppRoutes.events,
        tokenStore: store,
        adapter: FakeHttpAdapter.answers(401, '{"detail": "Token is invalid"}'),
      );

      expect(find.byType(WelcomePage), findsOneWidget);
      expect(_address(router), AppRoutes.welcome);
      expect(store.session, isNull);
    });
  });

  group('the login changes while the app runs', () {
    testWidgets('a user who logs in leaves the Log in page for Home', (
      tester,
    ) async {
      final router = await pumpApp(
        tester,
        location: AppRoutes.login,
        signedIn: false,
      );
      expect(find.byType(LoginPage), findsOneWidget);

      await _container(tester)
          .read(authControllerProvider.notifier)
          .signIn(fakeLogin);
      await tester.pumpAndSettle();

      expect(find.byType(HomePage), findsOneWidget);
      expect(_address(router), AppRoutes.home);
    });

    testWidgets('a user who logs out leaves Home for Welcome', (tester) async {
      final router = await pumpApp(tester, location: AppRoutes.home);
      expect(find.byType(HomePage), findsOneWidget);

      await _container(tester).read(authControllerProvider.notifier).signOut();
      await tester.pumpAndSettle();

      expect(find.byType(WelcomePage), findsOneWidget);
      expect(find.byType(AppBottomBar), findsNothing);
      expect(_address(router), AppRoutes.welcome);
    });

    testWidgets('a call that the backend refuses for good (the refresh fails) '
        'sends the user to Welcome', (tester) async {
      final backend = FakeAuthBackend();
      final store = MemoryTokenStore(
        const AuthSession(accessToken: 'access-1', refreshToken: 'refresh-1'),
      );
      final router = await pumpApp(
        tester,
        location: AppRoutes.profile,
        tokenStore: store,
        adapter: backend.adapter,
      );
      expect(find.byType(AppBottomBar), findsOneWidget);

      // Later, the backend ends the login: the token is old, and the refresh
      // token is refused too.
      backend
        ..validAccess = 'access-0'
        ..refreshAnswer = (options) async {
          return jsonAnswer('{"detail": "Token is blacklisted"}', 401);
        };
      // The fake backend takes a moment to answer the refresh, so we move the
      // clock of the test forward before we wait for the result.
      final failed = expectLater(
        _container(tester).read(dioProvider).get<void>('things/'),
        throwsA(isA<DioException>()),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await failed;
      await tester.pumpAndSettle();

      expect(find.byType(WelcomePage), findsOneWidget);
      expect(_address(router), AppRoutes.welcome);
      expect(store.session, isNull);
    });
  });
}
