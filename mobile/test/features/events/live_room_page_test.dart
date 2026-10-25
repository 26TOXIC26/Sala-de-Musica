import 'package:app/app/router/app_routes.dart';
import 'package:app/features/events/create_room_page.dart';
import 'package:app/features/events/events_page.dart';
import 'package:app/features/events/live_room_header.dart';
import 'package:app/features/events/live_room_now_card.dart';
import 'package:app/features/events/live_room_page.dart';
import 'package:app/features/events/live_room_queue.dart';
import 'package:app/features/events/live_room_suggest_button.dart';
import 'package:app/features/events/live_room_top_bar.dart';
import 'package:app/shared/widgets/app_bottom_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The live room page (mini phase 4.13). The numbers come from the Figma frame "Live Room
// Session & Live Voting" (`1:1355`), 390 wide. Until 4.14 it shows the sample of the frame.

Future<GoRouter> _open(
  WidgetTester tester, {
  String location = '/events/abc',
  Size size = const Size(390, 1400),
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
    adapter: backend.adapter,
    settleTime: const Duration(milliseconds: 100),
  );
}

String _where(GoRouter router) =>
    router.routerDelegate.currentConfiguration.last.matchedLocation;

void main() {
  setUpAll(loadAppFonts);

  group('the address', () {
    testWidgets('/events/<id> opens the live room, with the id', (
      tester,
    ) async {
      await _open(tester, location: AppRoutes.eventRoomFor('abc-123'));

      final page = tester.widget<LiveRoomPage>(find.byType(LiveRoomPage));
      expect(page.eventId, 'abc-123');
    });

    testWidgets('it is not a tab: there is no bottom bar', (tester) async {
      await _open(tester);

      expect(find.byType(AppBottomBar), findsNothing);
    });

    testWidgets('/events is still the Events tab', (tester) async {
      await _open(tester, location: AppRoutes.events);

      expect(find.byType(EventsPage), findsOneWidget);
      expect(find.byType(LiveRoomPage), findsNothing);
    });

    testWidgets(
      '/events/create is still Create Room, not a room with the id create',
      (tester) async {
        await _open(tester, location: AppRoutes.createRoom);

        expect(find.byType(CreateRoomPage), findsOneWidget);
        expect(find.byType(LiveRoomPage), findsNothing);
      },
    );

    testWidgets(
      '/events/create/review is still the review (it goes back to the form: '
      'the draft is empty)',
      (tester) async {
        await _open(tester, location: AppRoutes.createRoomReview);

        expect(find.byType(LiveRoomPage), findsNothing);
        expect(find.byType(CreateRoomPage), findsOneWidget);
      },
    );
  });

  group('the page', () {
    testWidgets(
      'has the five blocks in the order of Figma: the bar, the header, the '
      'big card, the button, the queue',
      (tester) async {
        await _open(tester);

        final bar = tester.getRect(find.byType(LiveRoomTopBar));
        final header = tester.getRect(find.byType(LiveRoomHeader));
        final card = tester.getRect(find.byType(LiveRoomNowCard));
        final button = tester.getRect(find.byType(LiveRoomSuggestButton));
        final heading = tester.getRect(find.byType(LiveRoomQueueHeading));
        expect(bar.top, 0);
        expect(header.top, greaterThan(bar.bottom));
        expect(card.top, greaterThan(header.bottom));
        expect(button.top, greaterThan(card.bottom));
        expect(heading.top, greaterThan(button.bottom));
      },
    );

    testWidgets('the header starts 16 under the bar, with 20 on the sides', (
      tester,
    ) async {
      await _open(tester);

      final header = tester.getRect(find.byType(LiveRoomHeader));
      expect(header.left, 20);
      expect(header.width, 350);
      expect(header.top, 64 + 16);
    });

    testWidgets(
      'the big card is 16 under the header, the button 24 under the card, '
      'the queue 24 under the button; all with 20 on the sides',
      (tester) async {
        await _open(tester);

        final header = tester.getRect(find.byType(LiveRoomHeader));
        final card = tester.getRect(find.byType(LiveRoomNowCard));
        final button = tester.getRect(find.byType(LiveRoomSuggestButton));
        final heading = tester.getRect(find.byType(LiveRoomQueueHeading));
        expect(card.top - header.bottom, 16);
        expect(card.left, 20);
        expect(card.width, 350);
        expect(button.top - card.bottom, 24);
        expect(button, Rect.fromLTWH(20, button.top, 350, 48));
        expect(heading.top - button.bottom, 24);
        expect(heading.left, 20);
        expect(heading.width, 350);
      },
    );

    testWidgets(
      'the rows are 12 under the heading, 8 apart, 64 high, ranks 1 to 3',
      (tester) async {
        await _open(tester);

        final heading = tester.getRect(find.byType(LiveRoomQueueHeading));
        final rows = find.byType(LiveRoomTrackRow);
        expect(rows, findsNWidgets(3));
        final first = tester.getRect(rows.at(0));
        final second = tester.getRect(rows.at(1));
        final third = tester.getRect(rows.at(2));
        expect(first.top - heading.bottom, 12);
        expect(first.height, 64);
        expect(second.top - first.bottom, 8);
        expect(third.top - second.bottom, 8);
        expect(
          [
            for (var i = 0; i < 3; i++)
              tester.widget<LiveRoomTrackRow>(rows.at(i)).rank,
          ],
          [1, 2, 3],
        );
      },
    );

    testWidgets('the page ends 32 under the last row', (tester) async {
      await _open(tester, size: const Size(390, 700));

      await tester.drag(find.byType(LiveRoomNowCard), const Offset(0, -5000));
      await tester.pumpAndSettle();

      final last = tester.getRect(find.byType(LiveRoomTrackRow).last);
      final scroll = tester.getRect(find.byType(SingleChildScrollView));
      expect(scroll.bottom - last.bottom, 32);
    });

    testWidgets('it scrolls under the bar, which stays at the top', (
      tester,
    ) async {
      await _open(tester, size: const Size(390, 700));
      final before = tester.getRect(find.byType(LiveRoomHeader)).top;

      await tester.drag(find.byType(LiveRoomNowCard), const Offset(0, -200));
      await tester.pumpAndSettle();

      expect(tester.getRect(find.byType(LiveRoomHeader)).top, before - 200);
      expect(tester.getRect(find.byType(LiveRoomTopBar)).top, 0);
    });

    testWidgets('shows the room of the sample', (tester) async {
      await _open(tester);

      for (final text in [
        'LIVE ROOM',
        'Sunday Rooftop Session',
        'Maya Lin',
        'Public Room',
        'Voting active',
        'Daylight',
        'Suggest a track',
        'Up Next',
        'Democratic Queue',
        'Top voted plays next',
        'Borderline',
        'Telepatía',
        'Redbone',
        'Live Room Session',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
    });

    testWidgets(
      'has one tag NEXT, on the first song, and one vote button of mine',
      (tester) async {
        await _open(tester);

        expect(find.text('NEXT'), findsOneWidget);
        expect(
          tester.getRect(find.text('NEXT')).top,
          lessThan(tester.getRect(find.text('Telepatía')).top),
        );
        final selected = find.byWidgetPredicate(
          (widget) => widget is Semantics && widget.properties.selected == true,
        );
        expect(selected, findsOneWidget);
      },
    );

    testWidgets('nothing is drawn for what the backend does not have', (
      tester,
    ) async {
      await _open(tester);

      for (final word in [
        'listening',
        'just voted',
        'ON AIR',
        'Suggest Skip',
        'LIVE SYNC',
        'Crossfade',
        'Marcus',
        'votes in last',
        'Queued by',
        'Suggested by',
      ]) {
        expect(find.textContaining(word), findsNothing, reason: word);
      }
    });
  });

  group('the arrow of the bar', () {
    testWidgets('goes back to the page that opened the room', (tester) async {
      final router = await _open(tester, location: AppRoutes.createRoom);
      router.push(AppRoutes.eventRoomFor('abc'));
      await tester.pumpAndSettle();
      expect(find.byType(LiveRoomPage), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      expect(find.byType(LiveRoomPage), findsNothing);
      expect(find.byType(CreateRoomPage), findsOneWidget);
    });

    testWidgets(
      'goes to the Events tab when the room was opened by its address',
      (tester) async {
        final router = await _open(tester);

        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();

        expect(find.byType(EventsPage), findsOneWidget);
        expect(_where(router), AppRoutes.events);
      },
    );
  });

  group('more checks from the break run (4.13)', () {
    testWidgets('the bar covers the whole width from the left edge', (
      tester,
    ) async {
      await _open(tester);

      final bar = tester.getRect(find.byType(LiveRoomTopBar));
      expect(bar.left, 0);
      expect(bar.width, 390);
    });

    testWidgets('every block has the width of the page minus 40', (
      tester,
    ) async {
      await _open(tester);

      for (final type in [
        LiveRoomHeader,
        LiveRoomNowCard,
        LiveRoomSuggestButton,
        LiveRoomQueueHeading,
        LiveRoomTrackRow,
      ]) {
        final rect = tester.getRect(find.byType(type).first);
        expect(rect.left, 20, reason: '$type');
        expect(rect.width, 350, reason: '$type');
      }
    });
  });
}
