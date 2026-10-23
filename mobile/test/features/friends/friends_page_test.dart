import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/features/friends/friends_page.dart';
import 'package:app/features/friends/friends_view.dart';
import 'package:app/features/profile/profile_page.dart';
import 'package:app/features/welcome/welcome_page.dart';
import 'package:app/shared/widgets/app_bottom_bar.dart';
import 'package:app/shared/widgets/app_top_bar.dart';
import 'package:app/shared/widgets/empty_state.dart';
import 'package:app/shared/widgets/person_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The Friends page (mini phase 2.11): the top bar and the way in and out. The
// places of the tabs, the search box and the rows are in `friends_view_test.dart`.

Future<GoRouter> _open(
  WidgetTester tester, {
  String location = AppRoutes.friends,
  bool? signedIn,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  return pumpApp(tester, location: location, signedIn: signedIn);
}

String _address(GoRouter router) {
  return router.routeInformationProvider.value.uri.path;
}

void main() {
  setUpAll(loadAppFonts);

  group('the page', () {
    testWidgets('the top bar is 64 high: the arrow, the title Friends, and the '
        'profile button', (tester) async {
      await _open(tester);

      expect(
        tester.getRect(find.byType(AppTopBar)),
        const Rect.fromLTWH(0, 0, 390, 64),
      );
      expect(find.text('Friends'), findsOneWidget);
      expect(find.text('MUSIC ROOM'), findsOneWidget);
      expect(find.byTooltip('Back'), findsOneWidget);
      expect(find.byTooltip('Profile'), findsOneWidget);
    });

    testWidgets('it has no bottom bar (it covers the whole screen)', (
      tester,
    ) async {
      await _open(tester);

      expect(find.byType(AppBottomBar), findsNothing);
    });

    testWidgets('the page shows the friends of the Figma frame', (
      tester,
    ) async {
      await _open(tester);

      expect(find.byType(FriendsView), findsOneWidget);
      expect(find.byType(PersonRow), findsNWidgets(5));
      expect(find.text('Julian K.'), findsOneWidget);
      expect(find.text('Requests 2'), findsOneWidget);
      expect(find.byType(EmptyState), findsNothing);
      expect(tester.getRect(find.byType(PersonRow).first).top, 202);
    });

    testWidgets('?empty=true shows the empty state (a build that is not the '
        'release app)', (tester) async {
      await _open(tester, location: '${AppRoutes.friends}?empty=true');

      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.byType(PersonRow), findsNothing);
      expect(find.text('Friends 0'), findsOneWidget);
    });

    testWidgets('another value of empty shows the friends', (tester) async {
      await _open(tester, location: '${AppRoutes.friends}?empty=yes');

      expect(find.byType(EmptyState), findsNothing);
      expect(find.byType(PersonRow), findsNWidgets(5));
    });

    testWidgets('the page scrolls, with the top bar staying at the top', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await pumpApp(tester, location: AppRoutes.friends);

      final before = tester.getTopLeft(find.byType(PersonRow).first).dy;
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();

      expect(
        tester.getTopLeft(find.byType(PersonRow).first).dy,
        lessThan(before),
      );
      expect(tester.getTopLeft(find.byType(AppTopBar)).dy, 0);
    });
  });

  group('the way in and out', () {
    testWidgets('the arrow goes to the Profile tab', (tester) async {
      final router = await _open(tester);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      expect(find.byType(ProfilePage), findsOneWidget);
      expect(_address(router), AppRoutes.profile);
    });

    testWidgets('the profile button goes to the Profile tab', (tester) async {
      final router = await _open(tester);

      await tester.tap(find.byTooltip('Profile'));
      await tester.pumpAndSettle();

      expect(find.byType(ProfilePage), findsOneWidget);
      expect(_address(router), AppRoutes.profile);
    });

    testWidgets('a user who is not signed in cannot open it: Welcome', (
      tester,
    ) async {
      await _open(tester, signedIn: false);

      expect(find.byType(FriendsPage), findsNothing);
      expect(find.byType(WelcomePage), findsOneWidget);
    });

    testWidgets('the address is /profile/friends', (tester) async {
      final router = await _open(tester);

      expect(AppRoutes.friends, '/profile/friends');
      expect(_address(router), '/profile/friends');
    });

    testWidgets('the tab Friends is cyan, the others are not', (tester) async {
      await _open(tester);

      expect(
        tester.widget<Text>(find.text('Friends 12')).style!.color,
        AppColors.accentCyan,
      );
      expect(
        tester.widget<Text>(find.text('Sent')).style!.color,
        AppColors.textSoft,
      );
    });
  });
}
