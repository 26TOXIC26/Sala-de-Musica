import 'dart:async';

import 'package:app/app/router/app_routes.dart';
import 'package:app/features/events/create_room_page.dart';
import 'package:app/features/events/create_room_step_bar.dart';
import 'package:app/features/events/events_page.dart';
import 'package:app/features/events/room_identity_section.dart';
import 'package:app/features/events/room_place_card.dart';
import 'package:app/features/events/room_time_tile.dart';
import 'package:app/features/events/time_and_place_section.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/features/welcome/welcome_page.dart';
import 'package:app/shared/widgets/app_bottom_bar.dart';
import 'package:app/shared/widgets/app_text_field.dart';
import 'package:app/shared/widgets/frosted_top_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The Create Room page, step 1 of 2, top part (mini phase 4.7). The numbers come from
// the Figma frame "Music Room — Create Room" (`1:1098`), 390 wide. The page scrolls
// under the frosted top bar; the cover picker of Figma is not drawn.

Future<GoRouter> _open(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  String location = AppRoutes.createRoom,
  bool? signedIn,
  DateTime? now,
}) async {
  tester.view.physicalSize = size;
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
    settleTime: const Duration(milliseconds: 100),
    // The time of the tests: Sunday 25 October 2026, 8:30 PM (the page starts the
    // event at the next full hour).
    overrides: [
      clockProvider.overrideWithValue(
        () => now ?? DateTime(2026, 10, 25, 20, 30),
      ),
    ],
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('the places', () {
    testWidgets('the page has its own address, and no bottom bar', (
      tester,
    ) async {
      final router = await _open(tester);

      expect(find.byType(CreateRoomPage), findsOneWidget);
      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        '/events/create',
      );
      expect(find.byType(AppBottomBar), findsNothing);
    });

    testWidgets('the top bar is 64 high at the top, with "Create Room"', (
      tester,
    ) async {
      await _open(tester);

      expect(
        tester.getRect(find.byType(FrostedTopBar)),
        const Rect.fromLTWH(0, 0, 390, 64),
      );
      expect(
        tester.widget<FrostedTopBar>(find.byType(FrostedTopBar)).title,
        'Create Room',
      );
      expect(find.text('Create Room'), findsOneWidget);
    });

    testWidgets('the step line is under the top bar, 20 from the sides: 350 x '
        '34 at y 64', (tester) async {
      await _open(tester);

      expect(
        tester.getRect(find.byType(CreateRoomStepBar)),
        const Rect.fromLTWH(20, 64, 350, 34),
      );
      expect(find.text('STEP 1 OF 2'), findsOneWidget);
    });

    testWidgets('Room Identity is 24 under the step line: the heading is at y '
        '122', (tester) async {
      await _open(tester);

      expect(
        tester.getRect(find.byType(RoomIdentitySection)).topLeft,
        const Offset(20, 122),
      );
      final heading = tester.getRect(find.text('Room Identity'));
      expect(heading.top, 122);
      expect(heading.left, closeTo(43, 0.001));
    });

    testWidgets('the title: the label at y 162, the box of 48 at y 184', (
      tester,
    ) async {
      await _open(tester);

      final label = tester.getRect(find.text('Session Title'));
      expect(label.top, 162);
      expect(label.left, 22);
      final field = tester.getRect(find.byType(AppTextField).first);
      expect(field, const Rect.fromLTWH(20, 162, 350, 70));
    });

    testWidgets('the description: the label at y 248, the box of 72 at y 270', (
      tester,
    ) async {
      await _open(tester);

      expect(
        tester.getRect(find.text('Atmosphere & Queue Etiquette')).top,
        248,
      );
      expect(
        tester.getRect(find.byType(AppTextField).last),
        const Rect.fromLTWH(20, 248, 350, 94),
      );
    });

    testWidgets('the covers of Figma are not there', (tester) async {
      await _open(tester);

      expect(find.text('Visual Persona & Sleeve'), findsNothing);
      expect(find.text('Upload Custom'), findsNothing);
    });

    testWidgets('a phone with a notch: everything is 47 lower', (tester) async {
      tester.view.padding = const FakeViewPadding(top: 47);
      addTearDown(tester.view.resetPadding);
      await _open(tester);

      expect(tester.getSize(find.byType(FrostedTopBar)).height, 64 + 47);
      expect(tester.getRect(find.byType(CreateRoomStepBar)).top, 64 + 47);
      expect(tester.getRect(find.text('Room Identity')).top, 122 + 47);
    });
  });

  group('what the user can do', () {
    testWidgets('type a title and a description', (tester) async {
      await _open(tester);

      await tester.enterText(
        find.byType(EditableText).first,
        'Midnight Grooves',
      );
      await tester.enterText(
        find.byType(EditableText).last,
        'Soul all night.\nOne vote each.',
      );
      await tester.pump();

      expect(find.text('Midnight Grooves'), findsOneWidget);
      expect(find.text('Soul all night.\nOne vote each.'), findsOneWidget);
    });

    testWidgets('a short window scrolls the page under the top bar, and the '
        'bar stays', (tester) async {
      await _open(tester, size: const Size(390, 300));

      await tester.drag(find.text('Room Identity'), const Offset(0, -100));
      await tester.pump();

      expect(tester.getTopLeft(find.byType(FrostedTopBar)).dy, 0);
      expect(tester.getRect(find.byType(FrostedTopBar)).height, 64);
      expect(tester.getRect(find.text('Room Identity')).top, lessThan(122));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'what was typed stays when the page is scrolled away and back',
      (tester) async {
        await _open(tester, size: const Size(390, 300));
        await tester.enterText(find.byType(EditableText).first, 'Kept');

        await tester.drag(find.text('Room Identity'), const Offset(0, -300));
        await tester.pumpAndSettle();
        await tester.drag(find.text('Room Identity'), const Offset(0, 300));
        await tester.pumpAndSettle();

        expect(find.text('Kept'), findsOneWidget);
      },
    );

    testWidgets('the arrow closes the page: back to the page that opened it', (
      tester,
    ) async {
      final router = await _open(tester, location: AppRoutes.events);
      unawaited(router.push<void>(AppRoutes.createRoom));
      await tester.pumpAndSettle();
      expect(find.byType(CreateRoomPage), findsOneWidget);

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      expect(find.byType(CreateRoomPage), findsNothing);
      expect(find.byType(EventsPage), findsOneWidget);
      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        AppRoutes.events,
      );
    });

    testWidgets('opened by its address, the arrow goes to the Events tab', (
      tester,
    ) async {
      final router = await _open(tester);
      expect(router.canPop(), isFalse);

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      expect(find.byType(EventsPage), findsOneWidget);
      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        AppRoutes.events,
      );
    });

    testWidgets('the profile button opens the Profile tab', (tester) async {
      final router = await _open(tester);

      await tester.tap(find.byTooltip('Profile'));
      await tester.pumpAndSettle();

      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        AppRoutes.profile,
      );
    });

    testWidgets('it comes up from the bottom, like Now Playing', (
      tester,
    ) async {
      final router = await _open(tester, location: AppRoutes.events);
      unawaited(router.push<void>(AppRoutes.createRoom));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));

      final during = tester.getTopLeft(find.byType(CreateRoomPage)).dy;
      expect(during, greaterThan(0));
      expect(during, lessThan(844));

      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byType(CreateRoomPage)).dy, 0);
    });
  });

  group('who can open it', () {
    testWidgets('a user who is not signed in goes to the Welcome page', (
      tester,
    ) async {
      final router = await _open(tester, signedIn: false);

      expect(find.byType(CreateRoomPage), findsNothing);
      expect(find.byType(WelcomePage), findsOneWidget);
      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        AppRoutes.welcome,
      );
    });
  });

  group('the end of the page', () {
    testWidgets('the last box is 24 above the bottom of the screen', (
      tester,
    ) async {
      await _open(tester, size: const Size(390, 300));

      await tester.drag(find.text('Room Identity'), const Offset(0, -2000));
      await tester.pumpAndSettle();

      expect(tester.getRect(find.byType(RoomPlaceCard)).bottom, 300 - 24);
    });

    testWidgets('a phone with a home bar: 34 more under the last box', (
      tester,
    ) async {
      tester.view.padding = const FakeViewPadding(bottom: 34);
      addTearDown(tester.view.resetPadding);
      await _open(tester, size: const Size(390, 300));

      await tester.drag(find.text('Room Identity'), const Offset(0, -2000));
      await tester.pumpAndSettle();

      expect(tester.getRect(find.byType(RoomPlaceCard)).bottom, 300 - 24 - 34);
      // The top bar does not take the home bar: it is 64 high.
      expect(tester.getSize(find.byType(FrostedTopBar)).height, 64);
    });
  });

  group('the time and the place', () {
    testWidgets(
      'the heading is 24 under the description, with the clock icon',
      (tester) async {
        await _open(tester);

        final heading = tester.getRect(find.text('Time & Spatial Anchor'));
        expect(heading.top, 366);
        expect(heading.height, 24);
        expect(
          tester.getRect(find.byType(TimeAndPlaceSection)).topLeft,
          const Offset(20, 366),
        );
      },
    );

    testWidgets('the two tiles are 16 under the heading: 169 x 68, 12 apart', (
      tester,
    ) async {
      await _open(tester);

      final tiles = find.byType(RoomTimeTile);
      expect(tiles, findsNWidgets(2));
      expect(
        tester.getRect(tiles.at(0)),
        const Rect.fromLTWH(20, 406, 169, 68),
      );
      expect(
        tester.getRect(tiles.at(1)),
        const Rect.fromLTWH(201, 406, 169, 68),
      );
    });

    testWidgets('the event starts at the next full hour and closes 5 hours '
        'later: 9:00 PM Tonight, 2:00 AM +1 Day', (tester) async {
      await _open(tester);

      expect(find.text('9:00 PM'), findsOneWidget);
      expect(find.text('Tonight'), findsOneWidget);
      expect(find.text('2:00 AM'), findsOneWidget);
      expect(find.text('+1 Day'), findsOneWidget);
    });

    testWidgets('at 9:00 in the morning: 10:00 AM Today, closes 3:00 PM with '
        'no pill', (tester) async {
      await _open(tester, now: DateTime(2026, 10, 25, 9, 0));

      expect(find.text('10:00 AM'), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('3:00 PM'), findsOneWidget);
      expect(find.text('+1 Day'), findsNothing);
    });

    testWidgets('at 11:30 in the evening the next full hour is after '
        'midnight: 12:00 AM Tomorrow, closes 5:00 AM', (tester) async {
      await _open(tester, now: DateTime(2026, 10, 25, 23, 30));

      expect(find.text('12:00 AM'), findsOneWidget);
      expect(find.text('Tomorrow'), findsOneWidget);
      expect(find.text('5:00 AM'), findsOneWidget);
    });

    testWidgets('the place card is 16 under the tiles, 350 wide, with no place '
        'yet', (tester) async {
      await _open(tester);

      final card = find.byType(RoomPlaceCard);
      final rect = tester.getRect(card);
      expect(rect.left, 20);
      expect(rect.top, 490);
      expect(rect.width, 350);
      expect(find.text('No place yet'), findsOneWidget);
      expect(
        find.text('Add your position to keep the votes inside the venue.'),
        findsOneWidget,
      );
      expect(tester.widget<RoomPlaceCard>(card).hasPlace, isFalse);
    });

    testWidgets('the hardware and Active Radar of Figma are not there', (
      tester,
    ) async {
      await _open(tester);

      expect(find.textContaining('Sonos'), findsNothing);
      expect(find.textContaining('Radar'), findsNothing);
      expect(find.text('Brooklyn Loft Studio'), findsNothing);
    });
  });
}
