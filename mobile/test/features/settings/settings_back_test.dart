import 'package:app/app/router/app_routes.dart';
import 'package:app/features/profile/profile_page.dart';
import 'package:app/features/settings/settings_page.dart';
import 'package:app/features/welcome/welcome_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/pump_app.dart';

// The back arrow of Settings (6.5): it goes back to the page under Settings when Settings
// was put over one (the page Can't reach the server); otherwise to the Profile tab, which
// sends a user who is not signed in to Welcome.

String _path(GoRouter router) =>
    router.routerDelegate.currentConfiguration.uri.path;

Future<GoRouter> _open(
  WidgetTester tester, {
  required String location,
  bool signedIn = true,
}) async {
  tester.view.physicalSize = const Size(390, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final backend = FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken;
  return pumpApp(
    tester,
    location: location,
    signedIn: signedIn,
    adapter: backend.adapter,
  );
}

void main() {
  testWidgets('opened with the gear of Profile: the arrow goes to Profile', (
    tester,
  ) async {
    final router = await _open(tester, location: AppRoutes.profile);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.byType(ProfilePage), findsOneWidget);
    expect(_path(router), AppRoutes.profile);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'opened at its address (a reload on /settings): the arrow goes to Profile',
    (tester) async {
      final router = await _open(tester, location: AppRoutes.settings);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      expect(find.byType(ProfilePage), findsOneWidget);
      expect(_path(router), AppRoutes.profile);
    },
  );

  testWidgets('a user who is not signed in: the arrow goes to Welcome', (
    tester,
  ) async {
    final router = await _open(
      tester,
      location: AppRoutes.welcome,
      signedIn: false,
    );
    await tester.tap(find.text('Open Settings (/settings)'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.byType(WelcomePage), findsOneWidget);
    expect(_path(router), AppRoutes.welcome);
  });
}
