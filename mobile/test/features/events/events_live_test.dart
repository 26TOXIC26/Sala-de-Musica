import 'dart:async';
import 'dart:convert';

import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/core/location/distance.dart';
import 'package:app/core/location/location_service.dart';
import 'package:app/data/events_controller.dart';
import 'package:app/features/events/event_filter_bar.dart';
import 'package:app/features/events/events_intro.dart';
import 'package:app/features/events/events_page.dart';
import 'package:app/features/events/events_section_header.dart';
import 'package:app/features/events/invitation_card.dart';
import 'package:app/features/events/live_near_you_card.dart';
import 'package:app/features/events/popular_event_card.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/empty_state.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/fake_location_service.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// What the Events tab does with the events of the backend (mini phase 4.6): it loads
// them, shows the three sections, filters them with the chips and the search box, and
// reads the position only when the user turns *Nearby* on. The places of the parts are
// in `events_page_test.dart`; the rules are in `events_sections_test.dart`.

/// The time of the tests (the time of the phone, no zone).
final _now = DateTime(2026, 10, 25, 20, 0);

/// The seed venue, and a point 111 meters to the north of it.
const _venue = GeoPoint(48.8966, 2.3184);
const _closeBy = GeoPoint(48.8976, 2.3184);

FakeAuthBackend _backend() {
  return FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken;
}

Future<void> _open(
  WidgetTester tester,
  FakeAuthBackend backend, {
  FakeLocationService? location,
  Size size = const Size(390, 1700),
  bool settle = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await pumpApp(
    tester,
    location: AppRoutes.events,
    adapter: backend.adapter,
    settle: settle,
    settleTime: const Duration(milliseconds: 100),
    overrides: [
      clockProvider.overrideWithValue(() => _now),
      locationServiceProvider.overrideWithValue(
        location ?? FakeLocationService(_closeBy),
      ),
    ],
  );
}

/// The word on a chip of the row (the cards have words like *Public* too).
Finder _chip(String label) {
  return find.descendant(
    of: find.byType(EventFilterBar),
    matching: find.text(label),
  );
}

Color _chipColor(WidgetTester tester, String label) {
  return tester
      .widget<Material>(
        find.ancestor(of: _chip(label), matching: find.byType(Material)).first,
      )
      .color!;
}

/// Scrolls the row of chips to its end, so that *Invite-only* can be tapped.
Future<void> _scrollChips(WidgetTester tester) async {
  await tester.drag(find.byType(EventFilterBar), const Offset(-300, 0));
  await tester.pumpAndSettle();
}

/// The titles of the sections, in order.
List<String> _sectionTitles(WidgetTester tester) {
  return [
    for (final header in tester.widgetList<EventsSectionHeader>(
      find.byType(EventsSectionHeader),
    ))
      header.title,
  ];
}

/// The texts of the popular cards that show a title.
bool _popular(String title) => find
    .descendant(of: find.byType(PopularEventCard), matching: find.text(title))
    .evaluate()
    .isNotEmpty;

Future<ResponseBody> _serverIsOff(RequestOptions options) async {
  throw DioException.connectionError(
    requestOptions: options,
    reason: 'The server is off (a fake, for the test).',
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('loading', () {
    testWidgets('a spinner while the events load, and the top is there '
        'already', (tester) async {
      final answer = Completer<void>();
      final backend = _backend();
      backend.eventsAnswer = (options) async {
        await answer.future;
        return jsonAnswer(jsonEncode(backend.events), 200);
      };
      await _open(tester, backend, settle: false);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(EventsSectionHeader), findsNothing);
      expect(find.text('Discover Events'), findsOneWidget);
      expect(find.byType(EventFilterBar), findsOneWidget);

      answer.complete();
      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Popular Tonight'), findsOneWidget);
    });

    testWidgets('the calls are made once, and the chips do not call again', (
      tester,
    ) async {
      final backend = _backend();
      await _open(tester, backend);

      await tester.tap(_chip('Public'));
      await tester.pump();
      await tester.tap(_chip('Live now'));
      await tester.pump();
      await tester.enterText(find.byType(EditableText), 'party');
      await tester.pump();

      expect(backend.eventsCalls, 1);
      expect(backend.invitationsCalls, 1);
    });

    testWidgets('a problem: the banner with Try again; a tap loads again', (
      tester,
    ) async {
      var serverIsBack = false;
      final backend = _backend()
        ..eventsAnswer = (options) async {
          if (!serverIsBack) return _serverIsOff(options);
          return jsonAnswer(jsonEncode([sampleEvent()]), 200);
        };
      await _open(tester, backend);

      expect(find.byType(AppBanner), findsOneWidget);
      expect(find.byType(EventsSectionHeader), findsNothing);
      expect(find.text('Try again'), findsOneWidget);
      // The top of the page is still there.
      expect(find.byType(EventFilterBar), findsOneWidget);

      serverIsBack = true;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(find.byType(AppBanner), findsNothing);
      expect(find.text('42 School Rooftop Party'), findsOneWidget);
      expect(backend.eventsCalls, 2);
    });
  });

  group('the events of the backend', () {
    testWidgets('the seed event is listed in Popular Tonight with what the '
        'backend knows', (tester) async {
      await _open(tester, _backend());

      expect(_sectionTitles(tester), ['Popular Tonight']);
      final card = find.byType(PopularEventCard);
      expect(card, findsOneWidget);
      expect(
        find.descendant(
          of: card,
          matching: find.text('42 School Rooftop Party'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.text('Alice Wonder')),
        findsOneWidget,
      );
      // No time window: always open.
      expect(
        find.descendant(of: card, matching: find.text('Live now')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.text('Public')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: card,
          matching: find.text('Queue: 3 tracks', findRichText: true),
        ),
        findsOneWidget,
      );
    });

    testWidgets('Popular Tonight has no word on the right (no See all)', (
      tester,
    ) async {
      await _open(tester, _backend());

      final header = tester.widget<EventsSectionHeader>(
        find.byType(EventsSectionHeader),
      );
      expect(header.label, isNull);
      expect(header.showChevron, isFalse);
      expect(find.text('See all'), findsNothing);
    });

    testWidgets('nothing says Radar active or Live Near You until Nearby is '
        'on', (tester) async {
      await _open(tester, _backend());

      expect(find.text('Radar active'), findsNothing);
      expect(find.byType(LiveNearYouCard), findsNothing);
    });

    testWidgets('the cards are in the order of the queue: the longest first', (
      tester,
    ) async {
      final backend = _backend()
        ..events = [
          sampleEvent(id: 'a', title: 'Small one', tracks: 1),
          sampleEvent(id: 'b', title: 'Big one', tracks: 12),
          sampleEvent(id: 'c', title: 'Empty one', tracks: 0),
        ];
      await _open(tester, backend);

      final titles = [
        for (final card in tester.widgetList<PopularEventCard>(
          find.byType(PopularEventCard),
        ))
          card.title,
      ];
      expect(titles, ['Big one', 'Small one', 'Empty one']);
    });

    testWidgets('a private event shows the lock pill; the queue says its '
        'length', (tester) async {
      final backend = _backend()
        ..events = [
          sampleEvent(id: 'a', title: 'Secret', isPublic: false, tracks: 1),
          sampleEvent(id: 'b', title: 'Quiet', tracks: 0),
        ];
      await _open(tester, backend);

      expect(find.text('Invite-only'), findsWidgets);
      expect(find.text('Queue: 1 track', findRichText: true), findsOneWidget);
      expect(find.text('Queue: empty', findRichText: true), findsOneWidget);
    });

    testWidgets('a card has no photo yet: the dark tile with a note', (
      tester,
    ) async {
      await _open(tester, _backend());

      expect(find.byType(Image), findsNothing);
      expect(
        tester.widget<PopularEventCard>(find.byType(PopularEventCard)).image,
        isNull,
      );
    });

    testWidgets('an event that is over is not listed', (tester) async {
      final backend = _backend()
        ..events = [
          sampleEvent(
            id: 'old',
            title: 'Last night',
            windowStart: '2026-10-24T20:00:00',
            windowEnd: '2026-10-25T02:00:00',
          ),
          sampleEvent(id: 'open', title: 'Open one'),
        ];
      await _open(tester, backend);

      expect(_popular('Last night'), isFalse);
      expect(_popular('Open one'), isTrue);
    });

    testWidgets('no event at all: the empty state, with a word that fits', (
      tester,
    ) async {
      final backend = _backend()..events = [];
      await _open(tester, backend);

      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text('No events found'), findsOneWidget);
      // Live now is on at the start, so the words talk about the filter.
      expect(
        find.text('Try another word, or turn a filter off.'),
        findsOneWidget,
      );

      await tester.tap(_chip('Live now'));
      await tester.pump();

      expect(find.text('Nobody has made an event yet.'), findsOneWidget);
    });
  });

  group('Your Invitations', () {
    FakeAuthBackend withInvitation() {
      final invitation = sampleEvent(
        id: 'inv',
        title: 'Midnight Grooves',
        creatorName: 'Julian',
        isPublic: false,
        windowStart: '2026-10-25T22:00:00',
        windowEnd: '2026-10-26T03:00:00',
      );
      return _backend()
        ..events = [sampleEvent(), invitation]
        ..invitations = [invitation];
    }

    testWidgets('the invitation is a card with the host, the event and the '
        'time, and the count in the header', (tester) async {
      await _open(tester, withInvitation());

      expect(_sectionTitles(tester), ['Your Invitations', 'Popular Tonight']);
      final header = tester.widget<EventsSectionHeader>(
        find.byType(EventsSectionHeader).first,
      );
      expect(header.label, '1 pending');
      expect(find.text('Julian invited you'), findsOneWidget);
      expect(find.text('“Midnight Grooves”'), findsOneWidget);
      expect(find.text('Tonight at 10:00 PM'), findsOneWidget);
    });

    testWidgets('the invited event is not in Popular Tonight too', (
      tester,
    ) async {
      await _open(tester, withInvitation());

      expect(_popular('Midnight Grooves'), isFalse);
      expect(_popular('42 School Rooftop Party'), isTrue);
    });

    testWidgets('several invitations: a card each, 8 apart, and the count', (
      tester,
    ) async {
      final backend = _backend()
        ..invitations = [
          sampleEvent(id: 'i1', title: 'One'),
          sampleEvent(id: 'i2', title: 'Two'),
          sampleEvent(id: 'i3', title: 'Three'),
        ];
      await _open(tester, backend);

      final cards = find.byType(InvitationCard);
      expect(cards, findsNWidgets(3));
      expect(
        tester.getTopLeft(cards.at(1)).dy - tester.getRect(cards.at(0)).bottom,
        8,
      );
      expect(
        tester
            .widget<EventsSectionHeader>(find.byType(EventsSectionHeader).first)
            .label,
        '3 pending',
      );
    });

    testWidgets('Decline hides the invitation (and the section when it was '
        'the last one); nothing is sent', (tester) async {
      final backend = withInvitation();
      await _open(tester, backend);

      await tester.tap(find.text('Decline'));
      await tester.pump();

      expect(find.byType(InvitationCard), findsNothing);
      expect(_sectionTitles(tester), ['Popular Tonight']);
      // The event does not come back in Popular Tonight.
      expect(_popular('Midnight Grooves'), isFalse);
      expect(backend.log.where((line) => line.startsWith('POST')), isEmpty);
    });

    testWidgets('Decline hides only that invitation', (tester) async {
      final backend = _backend()
        ..invitations = [
          sampleEvent(id: 'i1', title: 'One', creatorName: 'Ann'),
          sampleEvent(id: 'i2', title: 'Two', creatorName: 'Bea'),
        ];
      await _open(tester, backend);

      await tester.tap(find.text('Decline').first);
      await tester.pump();

      expect(find.byType(InvitationCard), findsOneWidget);
      expect(find.text('Bea invited you'), findsOneWidget);
      expect(
        tester
            .widget<EventsSectionHeader>(find.byType(EventsSectionHeader).first)
            .label,
        '1 pending',
      );
    });

    testWidgets('the chips do not hide the invitation, the search does', (
      tester,
    ) async {
      final backend = _backend()
        ..invitations = [
          sampleEvent(
            id: 'i1',
            title: 'Next week',
            windowStart: '2026-11-02T20:00:00',
          ),
        ];
      await _open(tester, backend);

      // Live now is on and the event starts next week: it is still there.
      expect(find.byType(InvitationCard), findsOneWidget);
      expect(find.text('Nov 2 at 8:00 PM'), findsOneWidget);

      await tester.enterText(find.byType(EditableText), 'zzz');
      await tester.pump();

      expect(find.byType(InvitationCard), findsNothing);
    });

    testWidgets('a failing invitations call is the same banner', (
      tester,
    ) async {
      final backend = _backend()..invitationsAnswer = _serverIsOff;
      await _open(tester, backend);

      expect(find.byType(AppBanner), findsOneWidget);
      expect(find.byType(EventsSectionHeader), findsNothing);
    });
  });

  group('the chips', () {
    FakeAuthBackend withThreeEvents() {
      return _backend()
        ..events = [
          sampleEvent(id: 'live', title: 'Live one'),
          sampleEvent(
            id: 'soon',
            title: 'Soon one',
            windowStart: '2026-10-25T20:30:00',
          ),
          sampleEvent(
            id: 'late',
            title: 'Late one',
            windowStart: '2026-10-26T20:30:00',
            isPublic: false,
          ),
        ];
    }

    testWidgets('Live now is on at the start: only the live event', (
      tester,
    ) async {
      await _open(tester, withThreeEvents());

      expect(_chipColor(tester, 'Live now'), AppColors.actionPrimary);
      expect(_popular('Live one'), isTrue);
      expect(_popular('Soon one'), isFalse);
      expect(_popular('Late one'), isFalse);
    });

    testWidgets('with every chip off, every event is there', (tester) async {
      await _open(tester, withThreeEvents());

      await tester.tap(_chip('Live now'));
      await tester.pump();

      expect(_popular('Live one'), isTrue);
      expect(_popular('Soon one'), isTrue);
      expect(_popular('Late one'), isTrue);
    });

    testWidgets('Starting soon: the event that starts in 30 minutes', (
      tester,
    ) async {
      await _open(tester, withThreeEvents());

      await tester.tap(_chip('Live now'));
      await tester.tap(_chip('Starting soon'));
      await tester.pump();

      expect(_popular('Soon one'), isTrue);
      expect(_popular('Live one'), isFalse);
      expect(_popular('Late one'), isFalse);
    });

    testWidgets('Live now with Starting soon: live or about to start', (
      tester,
    ) async {
      await _open(tester, withThreeEvents());

      await tester.tap(_chip('Starting soon'));
      await tester.pump();

      expect(_popular('Live one'), isTrue);
      expect(_popular('Soon one'), isTrue);
      expect(_popular('Late one'), isFalse);
    });

    testWidgets('Invite-only: the private event', (tester) async {
      await _open(tester, withThreeEvents());

      await tester.tap(_chip('Live now'));
      await _scrollChips(tester);
      await tester.tap(_chip('Invite-only'));
      await tester.pump();

      expect(_popular('Late one'), isTrue);
      expect(_popular('Live one'), isFalse);
    });

    testWidgets('Public: the public ones', (tester) async {
      await _open(tester, withThreeEvents());

      await tester.tap(_chip('Live now'));
      await tester.tap(_chip('Public'));
      await tester.pump();

      expect(_popular('Live one'), isTrue);
      expect(_popular('Soon one'), isTrue);
      expect(_popular('Late one'), isFalse);
    });

    testWidgets('a filter that matches nothing shows the empty state', (
      tester,
    ) async {
      await _open(tester, withThreeEvents());

      await _scrollChips(tester);
      await tester.tap(_chip('Invite-only'));
      await tester.pump();

      expect(find.byType(PopularEventCard), findsNothing);
      expect(find.text('No events found'), findsOneWidget);
    });
  });

  group('the search box', () {
    FakeAuthBackend withTwoEvents() {
      return _backend()
        ..events = [
          sampleEvent(
            id: 'a',
            title: 'Jazz at the roof',
            description: 'Smooth and slow',
            creatorName: 'Ann',
          ),
          sampleEvent(
            id: 'b',
            title: 'Techno',
            description: 'Loud',
            creatorName: 'Zoe',
          ),
        ];
    }

    testWidgets('finds by the title, the description and the host', (
      tester,
    ) async {
      await _open(tester, withTwoEvents());

      await tester.enterText(find.byType(EditableText), 'jazz');
      await tester.pump();
      expect(_popular('Jazz at the roof'), isTrue);
      expect(_popular('Techno'), isFalse);

      await tester.enterText(find.byType(EditableText), 'loud');
      await tester.pump();
      expect(_popular('Techno'), isTrue);
      expect(_popular('Jazz at the roof'), isFalse);

      await tester.enterText(find.byType(EditableText), 'zoe');
      await tester.pump();
      expect(_popular('Techno'), isTrue);
    });

    testWidgets('a word that is nowhere: the empty state; clearing brings the '
        'events back', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester, withTwoEvents());

      await tester.enterText(find.byType(EditableText), 'nothing like this');
      await tester.pump();

      expect(find.text('No events found'), findsOneWidget);
      expect(find.byType(PopularEventCard), findsNothing);

      await tester.tap(find.bySemanticsLabel('Clear'));
      await tester.pump();

      expect(find.byType(PopularEventCard), findsNWidgets(2));
      handle.dispose();
    });
  });

  group('Nearby: the position is read only when the user asks', () {
    testWidgets('at the start nothing is asked', (tester) async {
      final location = FakeLocationService(_closeBy);
      await _open(tester, _backend(), location: location);

      expect(location.calls, 0);
    });

    testWidgets('the chip: reads the position, turns on, and shows Live Near '
        'You with the distance', (tester) async {
      final location = FakeLocationService(_closeBy);
      await _open(tester, _backend(), location: location);

      await tester.tap(_chip('Nearby'));
      await tester.pumpAndSettle();

      expect(location.calls, 1);
      expect(_chipColor(tester, 'Nearby'), AppColors.actionPrimary);
      expect(_sectionTitles(tester), ['Live Near You']);
      final header = tester.widget<EventsSectionHeader>(
        find.byType(EventsSectionHeader),
      );
      expect(header.label, 'Radar active');
      expect(header.labelColor, AppColors.actionPrimary);
      expect(header.leadingIconAsset, 'assets/icons/navigation_13.svg');
      final card = tester.widget<LiveNearYouCard>(find.byType(LiveNearYouCard));
      expect(card.title, '42 School Rooftop Party');
      expect(card.hostName, 'Alice Wonder');
      expect(card.distance, '111 m');
      expect(find.text('Live now · 111 m away'), findsOneWidget);
      // The live event is not in Popular Tonight too.
      expect(find.byType(PopularEventCard), findsNothing);
    });

    testWidgets('the radar button does the same as the chip', (tester) async {
      final location = FakeLocationService(_closeBy);
      await _open(tester, _backend(), location: location);

      await tester.tap(
        find.descendant(
          of: find.byType(EventsIntro),
          matching: find.byType(InkWell),
        ),
      );
      await tester.pumpAndSettle();

      expect(location.calls, 1);
      expect(_chipColor(tester, 'Nearby'), AppColors.actionPrimary);
      expect(find.byType(LiveNearYouCard), findsOneWidget);
    });

    testWidgets('a second tap turns Nearby off: the position is forgotten', (
      tester,
    ) async {
      final location = FakeLocationService(_closeBy);
      await _open(tester, _backend(), location: location);
      await tester.tap(_chip('Nearby'));
      await tester.pumpAndSettle();

      await tester.tap(_chip('Nearby'));
      await tester.pumpAndSettle();

      expect(_chipColor(tester, 'Nearby'), AppColors.surfaceCard);
      expect(find.byType(LiveNearYouCard), findsNothing);
      expect(find.text('Radar active'), findsNothing);
      expect(_popular('42 School Rooftop Party'), isTrue);

      // Turning it on again reads the position again.
      await tester.tap(_chip('Nearby'));
      await tester.pumpAndSettle();
      expect(location.calls, 2);
    });

    testWidgets('an event that is far is not shown when Nearby is on', (
      tester,
    ) async {
      final location = FakeLocationService(
        const GeoPoint(48.9266, 2.3184), // about 3.3 km from the venue
      );
      await _open(tester, _backend(), location: location);

      await tester.tap(_chip('Nearby'));
      await tester.pumpAndSettle();

      expect(find.byType(LiveNearYouCard), findsNothing);
      expect(find.byType(PopularEventCard), findsNothing);
      expect(find.text('No events found'), findsOneWidget);
    });

    testWidgets('the closest live event is Live Near You, the others stay in '
        'Popular Tonight', (tester) async {
      final backend = _backend()
        ..events = [
          sampleEvent(id: 'a', title: 'A little far', latitude: 48.9066),
          sampleEvent(id: 'b', title: 'The closest', latitude: 48.8976),
        ];
      await _open(tester, backend, location: FakeLocationService(_venue));

      await tester.tap(_chip('Nearby'));
      await tester.pumpAndSettle();

      expect(
        tester.widget<LiveNearYouCard>(find.byType(LiveNearYouCard)).title,
        'The closest',
      );
      expect(_popular('A little far'), isTrue);
      expect(_popular('The closest'), isFalse);
    });

    testWidgets('the user said no: a banner with the sentence, the chip stays '
        'off', (tester) async {
      final location = FakeLocationService(
        const LocationException(LocationProblem.denied),
      );
      await _open(tester, _backend(), location: location);

      await tester.tap(_chip('Nearby'));
      await tester.pumpAndSettle();

      expect(
        find.text('This needs your location. Allow it and try again.'),
        findsOneWidget,
      );
      expect(_chipColor(tester, 'Nearby'), AppColors.surfaceCard);
      expect(find.byType(LiveNearYouCard), findsNothing);
      // The list is still there.
      expect(_popular('42 School Rooftop Party'), isTrue);
    });

    testWidgets('Try again in the banner reads the position again; the banner '
        'goes when it works', (tester) async {
      final location = FakeLocationService(
        const LocationException(LocationProblem.servicesOff),
      );
      await _open(tester, _backend(), location: location);
      await tester.tap(_chip('Nearby'));
      await tester.pumpAndSettle();
      expect(
        find.text('Location is turned off. Turn it on and try again.'),
        findsOneWidget,
      );

      location.answer = _closeBy;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(location.calls, 2);
      expect(find.byType(AppBanner), findsNothing);
      expect(find.byType(LiveNearYouCard), findsOneWidget);
    });

    testWidgets('a problem goes away when the user tries Nearby again and '
        'it works', (tester) async {
      final location = FakeLocationService(
        const LocationException(LocationProblem.unavailable),
      );
      await _open(tester, _backend(), location: location);
      await tester.tap(_chip('Nearby'));
      await tester.pumpAndSettle();
      expect(find.byType(AppBanner), findsOneWidget);

      location.answer = _closeBy;
      await tester.tap(_chip('Nearby'));
      await tester.pumpAndSettle();

      expect(find.byType(AppBanner), findsNothing);
    });

    testWidgets('while the position is being read a second tap does nothing', (
      tester,
    ) async {
      final answer = Completer<GeoPoint>();
      final location = FakeLocationService(answer);
      await _open(tester, _backend(), location: location);

      await tester.tap(_chip('Nearby'));
      await tester.pump();
      await tester.tap(_chip('Nearby'));
      await tester.pump();
      expect(location.calls, 1);
      expect(_chipColor(tester, 'Nearby'), AppColors.surfaceCard);

      answer.complete(_closeBy);
      await tester.pumpAndSettle();

      expect(location.calls, 1);
      expect(_chipColor(tester, 'Nearby'), AppColors.actionPrimary);
    });

    testWidgets('an answer that comes after the user left the tab changes '
        'nothing and breaks nothing', (tester) async {
      final answer = Completer<GeoPoint>();
      final location = FakeLocationService(answer);
      await _open(tester, _backend(), location: location);
      await tester.tap(_chip('Nearby'));
      await tester.pump();

      // The page goes away (the user logs out, for example).
      await tester.pumpWidget(const SizedBox());
      answer.complete(_closeBy);
      await tester.pump();

      expect(tester.takeException(), isNull);
    });

    testWidgets('a problem that comes after the user left breaks nothing', (
      tester,
    ) async {
      final answer = Completer<GeoPoint>();
      final location = FakeLocationService(answer);
      await _open(tester, _backend(), location: location);
      await tester.tap(_chip('Nearby'));
      await tester.pump();

      await tester.pumpWidget(const SizedBox());
      answer.completeError(const LocationException(LocationProblem.denied));
      await tester.pump();

      expect(tester.takeException(), isNull);
    });
  });

  group('the sections together', () {
    testWidgets('the places: the three sections, 24 apart, with the cards 8 '
        'under their headers', (tester) async {
      final invitation = sampleEvent(
        id: 'inv',
        title: 'Midnight Grooves',
        isPublic: false,
      );
      final backend = _backend()
        ..events = [sampleEvent(), invitation]
        ..invitations = [invitation];
      await _open(tester, backend, location: FakeLocationService(_closeBy));
      await tester.tap(_chip('Nearby'));
      await tester.pumpAndSettle();
      // The seed event is the Live Near You card now; add one more for Popular.
      expect(_sectionTitles(tester), ['Live Near You', 'Your Invitations']);

      final headers = find.byType(EventsSectionHeader);
      // 64 + 182 + 24 (the banner of a problem is not there).
      expect(
        tester.getRect(headers.at(0)),
        const Rect.fromLTWH(20, 270, 350, 24),
      );
      // The card has no photo and no track: 160 + 16 + 52 + 16 + 4 + 48 + 16.
      expect(
        tester.getRect(find.byType(LiveNearYouCard)),
        const Rect.fromLTWH(20, 302, 350, 312),
      );
      expect(
        tester.getRect(headers.at(1)),
        const Rect.fromLTWH(20, 638, 350, 24),
      );
      expect(
        tester.getRect(find.byType(InvitationCard)),
        const Rect.fromLTWH(20, 670, 350, 145.5),
      );
    });

    testWidgets('Popular Tonight comes 24 under the last section', (
      tester,
    ) async {
      final invitation = sampleEvent(id: 'inv', title: 'Midnight Grooves');
      final backend = _backend()
        ..events = [sampleEvent(), invitation]
        ..invitations = [invitation];
      await _open(tester, backend);

      expect(_sectionTitles(tester), ['Your Invitations', 'Popular Tonight']);
      final headers = find.byType(EventsSectionHeader);
      expect(tester.getRect(headers.at(0)).top, 270);
      expect(
        tester.getRect(headers.at(1)).top -
            tester.getRect(find.byType(InvitationCard)).bottom,
        24,
      );
      expect(
        tester.getRect(find.byType(PopularEventCard)).top -
            tester.getRect(headers.at(1)).bottom,
        8,
      );
    });

    testWidgets('the events come from the logged in user, with their token', (
      tester,
    ) async {
      final backend = _backend();
      await _open(tester, backend);

      expect(backend.log, contains('GET events/ Bearer test-access-token'));
      expect(
        backend.log,
        contains('GET events/invitations/ Bearer test-access-token'),
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(EventsPage)),
      );
      expect(container.read(eventsProvider).value?.events, hasLength(1));
    });
  });

  group('the places of the loading, the banner and the empty state', () {
    testWidgets('the spinner is 32 under the 24 that follow the chips', (
      tester,
    ) async {
      final answer = Completer<void>();
      final backend = _backend();
      backend.eventsAnswer = (options) async {
        await answer.future;
        return jsonAnswer(jsonEncode(backend.events), 200);
      };
      await _open(tester, backend, settle: false);

      final chips = tester.getRect(find.byType(EventFilterBar));
      final spinner = tester.getRect(find.byType(CircularProgressIndicator));
      // The spinner is 36 high in the middle of a box that starts 32 down.
      expect(spinner.center.dx, 195);
      expect(spinner.top, chips.bottom + 24 + 32);
      expect(
        find.bySemanticsLabel('Loading events'),
        findsOneWidget,
        reason: 'a screen reader says what the spinner is',
      );
      answer.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('the empty state is 32 under the 24 that follow the chips, '
        'with the search icon', (tester) async {
      final backend = _backend()..events = [];
      await _open(tester, backend);

      final chips = tester.getRect(find.byType(EventFilterBar));
      expect(
        tester.getRect(find.byType(EmptyState)).top,
        chips.bottom + 24 + 32,
      );
      expect(
        find.descendant(
          of: find.byType(EmptyState),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is SvgPicture &&
                widget.bytesLoader is SvgAssetLoader &&
                (widget.bytesLoader as SvgAssetLoader).assetName ==
                    'assets/icons/search_x_40.svg',
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('the banner of a position problem is 16 under the chips, '
        '20 from the sides, and the sections follow 24 under it', (
      tester,
    ) async {
      final location = FakeLocationService(
        const LocationException(LocationProblem.denied),
      );
      await _open(tester, _backend(), location: location);
      await tester.tap(_chip('Nearby'));
      await tester.pumpAndSettle();

      final chips = tester.getRect(find.byType(EventFilterBar));
      final banner = tester.getRect(find.byType(AppBanner));
      expect(banner.left, 20);
      expect(banner.right, 370);
      expect(banner.top, chips.bottom + 16);
      expect(
        tester.getRect(find.byType(EventsSectionHeader)).top,
        banner.bottom + 24,
      );
    });

    testWidgets('the banner of a problem with the backend is 24 under the '
        'chips, 20 from the sides', (tester) async {
      final backend = _backend()..eventsAnswer = _serverIsOff;
      await _open(tester, backend);

      final chips = tester.getRect(find.byType(EventFilterBar));
      final banner = tester.getRect(find.byType(AppBanner));
      expect(banner.left, 20);
      expect(banner.right, 370);
      expect(banner.top, chips.bottom + 24);
    });
  });

  group('the space between the sections', () {
    testWidgets('only Popular Tonight: it starts at once, 24 under the chips', (
      tester,
    ) async {
      await _open(tester, _backend());

      expect(
        tester.getRect(find.byType(EventsSectionHeader)).top,
        tester.getRect(find.byType(EventFilterBar)).bottom + 24,
      );
    });

    testWidgets('Live Near You then Popular Tonight: 24 between them, and no '
        'invitations', (tester) async {
      final backend = _backend()
        ..events = [
          sampleEvent(id: 'a', title: 'Near'),
          sampleEvent(id: 'b', title: 'Other', latitude: 48.9066),
        ];
      await _open(tester, backend, location: FakeLocationService(_venue));
      await tester.tap(_chip('Nearby'));
      await tester.pumpAndSettle();

      expect(_sectionTitles(tester), ['Live Near You', 'Popular Tonight']);
      final headers = find.byType(EventsSectionHeader);
      expect(
        tester.getRect(headers.at(1)).top -
            tester.getRect(find.byType(LiveNearYouCard)).bottom,
        24,
      );
    });

    testWidgets('Popular Tonight cards are 8 apart', (tester) async {
      final backend = _backend()
        ..events = [
          sampleEvent(id: 'a', title: 'One', tracks: 3),
          sampleEvent(id: 'b', title: 'Two', tracks: 2),
          sampleEvent(id: 'c', title: 'Three', tracks: 1),
        ];
      await _open(tester, backend);

      final cards = find.byType(PopularEventCard);
      expect(cards, findsNWidgets(3));
      expect(
        tester.getTopLeft(cards.at(1)).dy - tester.getRect(cards.at(0)).bottom,
        8,
      );
      expect(
        tester.getTopLeft(cards.at(2)).dy - tester.getRect(cards.at(1)).bottom,
        8,
      );
    });
  });
}
