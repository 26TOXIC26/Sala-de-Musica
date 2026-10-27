import 'dart:ui' show Size;

import 'package:app/app/router/app_routes.dart';
import 'package:app/features/auth/forgot_password_page.dart';
import 'package:app/features/auth/login_page.dart';
import 'package:app/features/auth/password_updated_page.dart';
import 'package:app/features/auth/register_page.dart';
import 'package:app/features/auth/reset_password_page.dart';
import 'package:app/features/auth/verify_email_page.dart';
import 'package:app/features/dev/style_guide_page.dart';
import 'package:app/features/events/events_page.dart';
import 'package:app/features/home/home_page.dart';
import 'package:app/features/playlists/playlists_page.dart';
import 'package:app/features/profile/edit_profile_page.dart';
import 'package:app/features/profile/profile_page.dart';
import 'package:app/features/settings/settings_page.dart';
import 'package:app/features/welcome/welcome_page.dart';
import 'package:app/shared/widgets/app_bottom_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

/// The address that the app shows now, for example `/events`.
String _address(GoRouter router) {
  return router.routeInformationProvider.value.uri.path;
}

/// A tab of the bottom bar. (The page of a tab also writes its name, so we
/// look only inside the bar.)
Finder _tab(String label) {
  return find.descendant(
    of: find.byType(AppBottomBar),
    matching: find.text(label),
  );
}

/// Opens the Welcome page in a window that is tall enough for the whole page
/// (it is 930 pixels high, and the developer links are under it).
Future<GoRouter> _openWelcome(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 1100);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  return pumpApp(tester, location: AppRoutes.welcome);
}

void main() {
  // The Welcome page has long texts: with the real fonts they have their real
  // width (the test font is much wider and would make rows overflow).
  setUpAll(loadAppFonts);

  testWidgets('the app opens on the Home tab', (tester) async {
    final router = await pumpApp(tester);

    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(AppBottomBar), findsOneWidget);
    expect(_address(router), AppRoutes.home);
  });

  testWidgets('the plain address / goes to the Home tab', (tester) async {
    final router = await pumpApp(tester, location: '/');

    expect(find.byType(HomePage), findsOneWidget);
    expect(_address(router), AppRoutes.home);
  });

  testWidgets('a tap on a tab shows its page and changes the address', (
    tester,
  ) async {
    final router = await pumpApp(tester);

    final steps = <(String, String, Finder)>[
      ('Events', AppRoutes.events, find.byType(EventsPage)),
      ('Playlists', AppRoutes.playlists, find.byType(PlaylistsPage)),
      ('Profile', AppRoutes.profile, find.byType(ProfilePage)),
      ('Home', AppRoutes.home, find.byType(HomePage)),
    ];
    for (final (label, address, page) in steps) {
      await tester.tap(_tab(label));
      await tester.pumpAndSettle();

      expect(page, findsOneWidget, reason: label);
      expect(_address(router), address, reason: label);
    }
  });

  testWidgets('a tab that you left stays alive, so it keeps its place', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(_tab('Events'));
    await tester.pumpAndSettle();
    await tester.tap(_tab('Home'));
    await tester.pumpAndSettle();

    // The Events page is not on the screen now, but it is still there.
    expect(find.byType(EventsPage), findsNothing);
    expect(find.byType(EventsPage, skipOffstage: false), findsOneWidget);
  });

  testWidgets(
    'the Profile tab opens Settings, and the back button comes back',
    (tester) async {
      final router = await pumpApp(tester);

      await tester.tap(_tab('Profile'));
      await tester.pumpAndSettle();
      // The round button with the gear, at the top of the Profile page.
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();

      // Settings has its own address, and it covers the bottom bar.
      expect(find.byType(SettingsPage), findsOneWidget);
      expect(find.byType(AppBottomBar), findsNothing);
      expect(_address(router), AppRoutes.settings);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      expect(find.byType(ProfilePage), findsOneWidget);
      expect(_address(router), AppRoutes.profile);
    },
  );

  testWidgets('Settings can be opened by its address (a reload of the page)', (
    tester,
  ) async {
    final router = await pumpApp(tester, location: AppRoutes.settings);

    expect(find.byType(SettingsPage), findsOneWidget);
    expect(_address(router), AppRoutes.settings);
  });

  testWidgets('Edit profile has its own address, without the bottom bar, and '
      'its arrow goes to the Profile tab', (tester) async {
    final router = await pumpApp(tester, location: AppRoutes.editProfile);

    expect(AppRoutes.editProfile, '/profile/edit');
    // (The fake server is off, so the page shows its error: the page and its
    // top bar are there all the same.)
    expect(find.byType(EditProfilePage), findsOneWidget);
    expect(find.byType(AppBottomBar), findsNothing);
    expect(_address(router), AppRoutes.editProfile);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.byType(ProfilePage), findsOneWidget);
    expect(find.byType(AppBottomBar), findsOneWidget);
    expect(_address(router), AppRoutes.profile);
  });

  testWidgets('Register has its own address, without the bottom bar', (
    tester,
  ) async {
    final router = await pumpApp(tester, location: AppRoutes.register);

    expect(find.byType(RegisterPage), findsOneWidget);
    expect(find.byType(AppBottomBar), findsNothing);
    expect(_address(router), AppRoutes.register);
  });

  testWidgets('Verify email has its own address, and the email is in it', (
    tester,
  ) async {
    final router = await pumpApp(
      tester,
      location: AppRoutes.verifyEmailFor('maya+music@studio.cc'),
    );

    expect(find.byType(VerifyEmailPage), findsOneWidget);
    expect(find.byType(AppBottomBar), findsNothing);
    // `+` and `@` are written in a safe way in the address, and read back.
    expect(
      router.routeInformationProvider.value.uri.toString(),
      '/verify-email?email=maya%2Bmusic%40studio.cc',
    );
    expect(
      find.textContaining('maya+music@studio.cc.', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('Verify email still opens without an email in the address', (
    tester,
  ) async {
    await pumpApp(tester, location: AppRoutes.verifyEmail);

    expect(find.byType(VerifyEmailPage), findsOneWidget);
    expect(
      find.textContaining('your email.', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('Verify email: the back arrow and the link lead to Register', (
    tester,
  ) async {
    // A phone-sized window, so that the link under the big button is on the
    // screen.
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final router = await pumpApp(
      tester,
      location: AppRoutes.verifyEmailFor('maya@studio.cc'),
    );

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(RegisterPage), findsOneWidget);
    expect(_address(router), AppRoutes.register);

    // The same with the link under the big button.
    router.go(AppRoutes.verifyEmailFor('maya@studio.cc'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use a different email'));
    await tester.pumpAndSettle();
    expect(find.byType(RegisterPage), findsOneWidget);
    expect(_address(router), AppRoutes.register);
  });

  testWidgets('Log in has its own address, without the bottom bar', (
    tester,
  ) async {
    final router = await pumpApp(tester, location: AppRoutes.login);

    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(AppBottomBar), findsNothing);
    expect(_address(router), AppRoutes.login);
  });

  testWidgets('Forgot password has its own address, without the bottom bar', (
    tester,
  ) async {
    final router = await pumpApp(tester, location: AppRoutes.forgotPassword);

    expect(find.byType(ForgotPasswordPage), findsOneWidget);
    expect(find.byType(AppBottomBar), findsNothing);
    expect(_address(router), AppRoutes.forgotPassword);
  });

  testWidgets('Reset password has its own address, without the bottom bar', (
    tester,
  ) async {
    final router = await pumpApp(tester, location: AppRoutes.resetPassword);

    expect(find.byType(ResetPasswordPage), findsOneWidget);
    expect(find.byType(AppBottomBar), findsNothing);
    expect(_address(router), AppRoutes.resetPassword);
  });

  testWidgets('Password updated has its own address, without the bottom bar', (
    tester,
  ) async {
    final router = await pumpApp(tester, location: AppRoutes.passwordUpdated);

    expect(find.byType(PasswordUpdatedPage), findsOneWidget);
    expect(find.byType(AppBottomBar), findsNothing);
    expect(_address(router), AppRoutes.passwordUpdated);
  });

  testWidgets('Welcome has its own address, without the bottom bar', (
    tester,
  ) async {
    final router = await pumpApp(tester, location: AppRoutes.welcome);

    expect(find.byType(WelcomePage), findsOneWidget);
    expect(find.byType(AppBottomBar), findsNothing);
    expect(_address(router), AppRoutes.welcome);
  });

  testWidgets('the Welcome page opens Log in, and the back arrow comes back', (
    tester,
  ) async {
    final router = await _openWelcome(tester);

    await tester.tap(find.text('Log in with Email'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    expect(_address(router), AppRoutes.login);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(WelcomePage), findsOneWidget);
    expect(_address(router), AppRoutes.welcome);
  });

  testWidgets(
    'the Welcome page opens Register, and the back arrow comes back',
    (tester) async {
      final router = await _openWelcome(tester);

      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();
      expect(find.byType(RegisterPage), findsOneWidget);
      expect(_address(router), AppRoutes.register);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(WelcomePage), findsOneWidget);
      expect(_address(router), AppRoutes.welcome);
    },
  );

  testWidgets(
    'the Welcome page opens Settings, and the back arrow goes back to '
    'Welcome (a user who is not signed in has no Profile tab)',
    (tester) async {
      final router = await _openWelcome(tester);

      await tester.tap(find.text('Open Settings (/settings)'));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsPage), findsOneWidget);
      expect(_address(router), AppRoutes.settings);

      // The arrow of Settings goes to the Profile tab. A user who is not signed
      // in cannot open it, so the guard sends them to Welcome.
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(WelcomePage), findsOneWidget);
      expect(_address(router), AppRoutes.welcome);
    },
  );

  testWidgets('the style guide has its own address, without the bottom bar', (
    tester,
  ) async {
    // The style guide has spinners that never stop, so we do not wait for
    // "nothing moves" (`settle: false`).
    final router = await pumpApp(
      tester,
      location: AppRoutes.styleGuide,
      settle: false,
    );

    expect(find.byType(StyleGuidePage), findsOneWidget);
    expect(find.byType(AppBottomBar), findsNothing);
    expect(_address(router), AppRoutes.styleGuide);
  });

  testWidgets('the style guide opened from Home: the back arrow comes back', (
    tester,
  ) async {
    final router = await pumpApp(tester);
    expect(find.byType(HomePage), findsOneWidget);

    // (6.1: the Home page has no link to it any more; the Welcome page keeps one.)
    router.go(AppRoutes.styleGuide);
    // Not `pumpAndSettle`: the style guide has spinners that never stop.
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(StyleGuidePage), findsOneWidget);
    expect(_address(router), AppRoutes.styleGuide);

    await tester.tap(find.byTooltip('Back to the app'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(HomePage), findsOneWidget);
    expect(_address(router), AppRoutes.home);
  });
}
