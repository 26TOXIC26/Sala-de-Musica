import 'package:app/app/music_room_app.dart';
import 'package:app/app/router/app_router.dart';
import 'package:app/app/router/app_routes.dart';
import 'package:app/features/dev/style_guide_page.dart';
import 'package:app/features/events/events_page.dart';
import 'package:app/features/home/home_page.dart';
import 'package:app/features/playlists/playlists_page.dart';
import 'package:app/features/profile/profile_page.dart';
import 'package:app/shared/widgets/app_bottom_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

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

/// Starts the whole app with a router that begins at [location].
Future<GoRouter> _startApp(
  WidgetTester tester, {
  String location = AppRoutes.home,
}) async {
  final router = createRouter(initialLocation: location);
  addTearDown(router.dispose);
  await tester.pumpWidget(MusicRoomApp(router: router));
  await tester.pumpAndSettle();
  return router;
}

void main() {
  testWidgets('the app opens on the Home tab', (tester) async {
    final router = await _startApp(tester);

    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(AppBottomBar), findsOneWidget);
    expect(_address(router), AppRoutes.home);
  });

  testWidgets('the plain address / goes to the Home tab', (tester) async {
    final router = await _startApp(tester, location: '/');

    expect(find.byType(HomePage), findsOneWidget);
    expect(_address(router), AppRoutes.home);
  });

  testWidgets('a tap on a tab shows its page and changes the address', (
    tester,
  ) async {
    final router = await _startApp(tester);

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
    await _startApp(tester);

    await tester.tap(_tab('Events'));
    await tester.pumpAndSettle();
    await tester.tap(_tab('Home'));
    await tester.pumpAndSettle();

    // The Events page is not on the screen now, but it is still there.
    expect(find.byType(EventsPage), findsNothing);
    expect(find.byType(EventsPage, skipOffstage: false), findsOneWidget);
  });

  testWidgets('the style guide has its own address, without the bottom bar', (
    tester,
  ) async {
    final router = await _startApp(tester, location: AppRoutes.styleGuide);

    expect(find.byType(StyleGuidePage), findsOneWidget);
    expect(find.byType(AppBottomBar), findsNothing);
    expect(_address(router), AppRoutes.styleGuide);
  });

  testWidgets('the Home page opens the style guide, and the back arrow comes '
      'back', (tester) async {
    final router = await _startApp(tester);

    await tester.tap(find.text('Open the style guide (/dev)'));
    await tester.pumpAndSettle();
    expect(find.byType(StyleGuidePage), findsOneWidget);
    expect(_address(router), AppRoutes.styleGuide);

    await tester.tap(find.byTooltip('Back to the app'));
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
    expect(_address(router), AppRoutes.home);
  });
}
