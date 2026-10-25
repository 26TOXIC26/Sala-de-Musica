import 'package:app/app/router/app_routes.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/core/location/distance.dart';
import 'package:app/core/location/location_service.dart';
import 'package:app/features/events/event_filter_bar.dart';
import 'package:app/features/events/events_page.dart';
import 'package:app/features/events/live_room_page.dart';
import 'package:app/features/events/popular_event_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/fake_location_service.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The Events tab opens the live room (mini phase 4.14): a tap on a card of *Popular
// Tonight*, *Join Room* on the card of *Live Near You*, and *Accept* on an invitation
// (plan 5.3: an invitation already gives access). The arrow of the room comes back.

const _seedId = '1e684429-2d40-4da5-8f23-37ad4b691cf7';
final _now = DateTime(2026, 10, 25, 20, 0);
const _closeBy = GeoPoint(48.8976, 2.3184);

Future<GoRouter> _open(WidgetTester tester, FakeAuthBackend backend) async {
  tester.view.physicalSize = const Size(390, 1700);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  return pumpApp(
    tester,
    location: AppRoutes.events,
    adapter: backend.adapter,
    settleTime: const Duration(milliseconds: 100),
    overrides: [
      clockProvider.overrideWithValue(() => _now),
      locationServiceProvider.overrideWithValue(FakeLocationService(_closeBy)),
    ],
  );
}

FakeAuthBackend _backend() {
  return FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken;
}

String _where(GoRouter router) =>
    router.routerDelegate.currentConfiguration.last.matchedLocation;

void main() {
  setUpAll(loadAppFonts);

  testWidgets(
    'a tap on a card of Popular Tonight opens the room of that event',
    (tester) async {
      final router = await _open(tester, _backend());

      await tester.tap(find.text('42 School Rooftop Party'));
      await tester.pumpAndSettle();

      expect(find.byType(LiveRoomPage), findsOneWidget);
      expect(_where(router), AppRoutes.eventRoomFor(_seedId));
      expect(find.text('Harder, Better, Faster, Stronger'), findsWidgets);
    },
  );

  testWidgets('the arrow of the room comes back to the Events tab', (
    tester,
  ) async {
    final router = await _open(tester, _backend());
    await tester.tap(find.text('42 School Rooftop Party'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.byType(EventsPage), findsOneWidget);
    expect(find.byType(LiveRoomPage), findsNothing);
    expect(_where(router), AppRoutes.events);
  });

  testWidgets('the right card opens its own room', (tester) async {
    final backend = _backend()
      ..events = [
        sampleEvent(id: 'a', title: 'Room A', tracks: 5),
        sampleEvent(id: 'b', title: 'Room B', tracks: 1),
      ];
    final router = await _open(tester, backend);

    await tester.tap(find.text('Room B'));
    await tester.pumpAndSettle();

    expect(_where(router), AppRoutes.eventRoomFor('b'));
    expect(find.text('Room B'), findsOneWidget);
  });

  testWidgets('Accept on an invitation opens the room', (tester) async {
    final invited = sampleEvent(id: 'inv-1', title: 'Midnight Grooves');
    final backend = _backend()
      ..events = [sampleEvent(), invited]
      ..invitations = [invited];
    final router = await _open(tester, backend);

    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();

    expect(find.byType(LiveRoomPage), findsOneWidget);
    expect(_where(router), AppRoutes.eventRoomFor('inv-1'));
  });

  testWidgets('Decline still only hides the invitation, and opens nothing', (
    tester,
  ) async {
    final invited = sampleEvent(id: 'inv-1', title: 'Midnight Grooves');
    final backend = _backend()
      ..events = [sampleEvent(), invited]
      ..invitations = [invited];
    await _open(tester, backend);

    await tester.tap(find.text('Decline'));
    await tester.pumpAndSettle();

    expect(find.byType(LiveRoomPage), findsNothing);
    expect(find.text('Midnight Grooves'), findsNothing);
  });

  testWidgets('Join Room on the card of Live Near You opens the room', (
    tester,
  ) async {
    final router = await _open(tester, _backend());
    await tester.tap(
      find.descendant(
        of: find.byType(EventFilterBar),
        matching: find.text('Nearby'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Join Room'));
    await tester.pumpAndSettle();

    expect(find.byType(LiveRoomPage), findsOneWidget);
    expect(_where(router), AppRoutes.eventRoomFor(_seedId));
  });

  testWidgets('a card that has no function does nothing and does not break', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PopularEventCard(
            isPublic: true,
            title: 'Alone',
            hostName: 'Me',
            info: PopularEventInfo.queue(2),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Alone'));

    expect(tester.takeException(), isNull);
    expect(find.byType(InkWell), findsNothing);
  });

  testWidgets('a card with a function has a tap area of the size of the card', (
    tester,
  ) async {
    var taps = 0;
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 350,
            child: PopularEventCard(
              isPublic: true,
              title: 'Tap me',
              hostName: 'Me',
              info: PopularEventInfo.queue(2),
              onTap: () => taps++,
            ),
          ),
        ),
      ),
    );

    expect(
      tester.getRect(find.byType(InkWell)),
      tester.getRect(find.byType(PopularEventCard)),
    );
    await tester.tap(find.text('Tap me'));
    expect(taps, 1);
    expect(ProviderScope, isNotNull);
  });

  testWidgets('the ripple of a card has the round corners of the card (16)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 350,
            child: PopularEventCard(
              isPublic: true,
              title: 'Ripple',
              hostName: 'Me',
              info: PopularEventInfo.queue(2),
              onTap: () {},
            ),
          ),
        ),
      ),
    );

    expect(
      tester.widget<InkWell>(find.byType(InkWell)).borderRadius,
      BorderRadius.circular(16),
    );
  });

  testWidgets('a screen reader hears the card as a button, with its texts', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 350,
            child: PopularEventCard(
              isPublic: true,
              title: 'Heard',
              hostName: 'Me',
              info: PopularEventInfo.queue(2),
              onTap: () {},
            ),
          ),
        ),
      ),
    );

    final node = tester.getSemantics(find.text('Heard'));
    expect(node.flagsCollection.isButton, isTrue);
    expect(node.label, contains('Heard'));
    handle.dispose();
  });
}
