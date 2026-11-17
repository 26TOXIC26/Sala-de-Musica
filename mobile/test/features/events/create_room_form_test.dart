import 'dart:async';

import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/core/location/distance.dart';
import 'package:app/core/location/location_service.dart';
import 'package:app/features/events/create_room_draft.dart';
import 'package:app/features/events/create_room_draft_provider.dart';
import 'package:app/features/events/create_room_footer.dart';
import 'package:app/features/events/create_room_page.dart';
import 'package:app/features/events/create_room_review_page.dart';
import 'package:app/features/events/events_page.dart';
import 'package:app/features/events/room_place_card.dart';
import 'package:app/features/events/room_radius_box.dart';
import 'package:app/features/events/room_rule_card.dart';
import 'package:app/features/events/room_time_tile.dart';
import 'package:app/features/events/voting_rule.dart';
import 'package:app/shared/widgets/app_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/fake_location_service.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// What the user can do on the Create Room form (mini phase 4.10): the values are kept,
// the problems show with their sentences, the times and the place can be changed, and
// the button at the bottom goes on to the review page only when everything is fine.

/// Sunday 25 October 2026, 8:30 PM: the event starts at 9:00 PM and closes at 2:00 AM.
final _now = DateTime(2026, 10, 25, 20, 30);
const _paris = GeoPoint(48.8966, 2.3184);

class _Page {
  _Page(this.router, this.container, this.location);

  final GoRouter router;
  final ProviderContainer container;
  final FakeLocationService location;

  CreateRoomDraft get draft => container.read(createRoomDraftProvider);
  CreateRoomDraftNotifier get notifier =>
      container.read(createRoomDraftProvider.notifier);
}

Future<_Page> _open(
  WidgetTester tester, {
  Size size = const Size(390, 1700),
  String location = AppRoutes.createRoom,
  FakeLocationService? fakeLocation,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final backend = FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken;
  final service = fakeLocation ?? FakeLocationService(_paris);
  final router = await pumpApp(
    tester,
    location: location,
    adapter: backend.adapter,
    settleTime: const Duration(milliseconds: 100),
    overrides: [
      clockProvider.overrideWithValue(() => _now),
      locationServiceProvider.overrideWithValue(service),
    ],
  );
  final container = ProviderScope.containerOf(
    tester.element(find.byType(MaterialApp)),
  );
  return _Page(router, container, service);
}

/// The address of the page on top (a pushed page is not the first of the stack).
String _where(_Page page) =>
    page.router.routerDelegate.currentConfiguration.last.matchedLocation;

Finder _reviewButton() => find.text('Review Room');

Future<void> _type(WidgetTester tester, String title) async {
  await tester.enterText(find.byType(EditableText).first, title);
  await tester.pump();
}

void main() {
  setUpAll(loadAppFonts);

  group('the values are kept', () {
    testWidgets('what the user types goes into the draft', (tester) async {
      final page = await _open(tester);

      await tester.enterText(
        find.byType(EditableText).first,
        'Midnight Grooves',
      );
      await tester.enterText(find.byType(EditableText).last, 'Soul all night');
      await tester.pump();

      expect(page.draft.title, 'Midnight Grooves');
      expect(page.draft.description, 'Soul all night');
    });

    testWidgets('the switch, the rule and the radius go into the draft', (
      tester,
    ) async {
      final page = await _open(tester);

      await tester.tap(find.text('Location + Time Restricted'));
      await tester.pump();
      final bar = find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).borderRadius ==
                BorderRadius.circular(999) &&
            tester.getSize(find.byWidget(widget)).height == 8,
      );
      await tester.tapAt(
        tester.getRect(bar.first).centerRight - const Offset(1, 0),
      );
      await tester.pump();
      await tester.tap(find.text('Private (Invite)'));
      await tester.pump();

      expect(page.draft.isPublic, isFalse);
      // The rule and the radius are kept, but a private room does not use them.
      expect(page.draft.rule, VotingRule.locationAndTime);
      expect(page.draft.radiusMeters, 110);
      expect(page.draft.effectiveRule, VotingRule.everyone);
    });

    testWidgets(
      'the page opens with what the draft has: the texts, the rule, the radius',
      (tester) async {
        final page = await _open(tester, location: AppRoutes.events);
        page.notifier
          ..setTitle('Kept title')
          ..setDescription('Kept description')
          ..setRule(VotingRule.locationAndTime)
          ..setRadius(80);

        unawaited(page.router.push<void>(AppRoutes.createRoom));
        await tester.pumpAndSettle();

        expect(find.text('Kept title'), findsOneWidget);
        expect(find.text('Kept description'), findsOneWidget);
        expect(find.text('80 meters'), findsOneWidget);
        expect(find.byType(RoomRadiusBox), findsOneWidget);
        expect(find.text('Public Room · 80 m geofence'), findsOneWidget);
      },
    );

    testWidgets(
      'close the page and open it again: the values are still there',
      (tester) async {
        final page = await _open(tester, location: AppRoutes.events);
        unawaited(page.router.push<void>(AppRoutes.createRoom));
        await tester.pumpAndSettle();
        await _type(tester, 'Come back to me');
        await tester.tap(find.text('Private (Invite)'));
        await tester.pump();

        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();
        expect(find.byType(EventsPage), findsOneWidget);
        unawaited(page.router.push<void>(AppRoutes.createRoom));
        await tester.pumpAndSettle();

        expect(find.text('Come back to me'), findsOneWidget);
        expect(
          find.text('Private Room · Everyone invited votes'),
          findsOneWidget,
        );
      },
    );

    testWidgets('the times are the ones of the draft: 9:00 PM and 2:00 AM', (
      tester,
    ) async {
      await _open(tester);

      final tiles = tester
          .widgetList<RoomTimeTile>(find.byType(RoomTimeTile))
          .toList();
      expect(tiles[0].time, '9:00 PM');
      expect(tiles[1].time, '2:00 AM');
    });
  });

  group('the button at the bottom', () {
    testWidgets('is under the rules: 32 under the last one, and the page ends '
        '24 under it', (tester) async {
      await _open(tester);

      final last = tester.getRect(find.byType(RoomRuleCard).last);
      final footer = tester.getRect(find.byType(CreateRoomFooter));
      expect(footer.top - last.bottom, 32);
      expect(footer.left, 20);
      expect(footer.width, 350);
      expect(footer.height, 100);
    });

    testWidgets('the line sums the room up and follows the choices', (
      tester,
    ) async {
      await _open(tester);
      expect(find.text('Public Room · Everyone votes'), findsOneWidget);

      await tester.tap(find.text('Invited Circle Only'));
      await tester.pump();
      expect(find.text('Public Room · Invited only'), findsOneWidget);

      // A private room has no rule: everyone invited votes.
      await tester.tap(find.text('Private (Invite)'));
      await tester.pump();
      expect(
        find.text('Private Room · Everyone invited votes'),
        findsOneWidget,
      );

      // The rule that was chosen is back with the public room.
      await tester.tap(find.text('Public (Nearby)'));
      await tester.pump();
      expect(find.text('Public Room · Invited only'), findsOneWidget);

      await tester.tap(find.text('Location + Time Restricted'));
      await tester.pump();
      expect(find.text('Public Room · 50 m geofence'), findsOneWidget);
    });

    testWidgets(
      'the dot is muted while the title is empty, green when the form '
      'is fine',
      (tester) async {
        await _open(tester);
        final dot = find.descendant(
          of: find.byType(CreateRoomFooter),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is DecoratedBox &&
                widget.decoration is BoxDecoration &&
                (widget.decoration as BoxDecoration).shape == BoxShape.circle,
          ),
        );
        Color color() =>
            (tester.widget<DecoratedBox>(dot).decoration as BoxDecoration)
                .color!;
        expect(color(), AppColors.textMuted);

        await _type(tester, 'A name');

        expect(color(), AppColors.statusSuccess);
      },
    );

    testWidgets('with a good form it opens the review page', (tester) async {
      final page = await _open(tester);
      await _type(tester, 'A name');

      await tester.tap(_reviewButton());
      await tester.pumpAndSettle();

      expect(find.byType(CreateRoomReviewPage), findsOneWidget);
      expect(_where(page), AppRoutes.createRoomReview);
    });

    testWidgets('Edit comes back to the form with everything kept, and no '
        'sentence of a problem', (tester) async {
      await _open(tester);
      await _type(tester, 'Kept on the way');
      await tester.enterText(find.byType(EditableText).last, 'And this');
      await tester.tap(find.text('Private (Invite)'));
      await tester.pump();

      await tester.tap(_reviewButton());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();

      expect(find.byType(CreateRoomPage), findsOneWidget);
      expect(find.text('Kept on the way'), findsOneWidget);
      expect(find.text('And this'), findsOneWidget);
      expect(
        find.text('Private Room · Everyone invited votes'),
        findsOneWidget,
      );
      expect(find.text('Give your room a name.'), findsNothing);
    });

    testWidgets(
      'a review page that was opened by its address with an empty draft goes '
      'to the form: there is nothing to review',
      (tester) async {
        final page = await _open(tester, location: AppRoutes.createRoomReview);

        expect(find.byType(CreateRoomPage), findsOneWidget);
        expect(find.byType(CreateRoomReviewPage), findsNothing);
        expect(_where(page), AppRoutes.createRoom);
      },
    );
  });

  group('the problems', () {
    testWidgets('at the start no sentence shows, also with an empty title', (
      tester,
    ) async {
      await _open(tester);

      expect(find.text('Give your room a name.'), findsNothing);
      expect(find.text('It must close after it starts.'), findsNothing);
      expect(find.text('Add your position to use this rule.'), findsNothing);
    });

    testWidgets('the button with no title: the sentence under the title, the '
        'page stays', (tester) async {
      final page = await _open(tester);

      await tester.tap(_reviewButton());
      await tester.pumpAndSettle();

      expect(find.text('Give your room a name.'), findsOneWidget);
      expect(find.byType(CreateRoomPage), findsOneWidget);
      expect(find.byType(CreateRoomReviewPage), findsNothing);
      expect(_where(page), AppRoutes.createRoom);
      // The sentence is the message of the title box (a line in the error color).
      final field = tester.widget<AppTextField>(
        find.byType(AppTextField).first,
      );
      expect(field.errorText, 'Give your room a name.');
    });

    testWidgets('the sentence goes away as soon as the user writes a title', (
      tester,
    ) async {
      await _open(tester);
      await tester.tap(_reviewButton());
      await tester.pumpAndSettle();
      expect(find.text('Give your room a name.'), findsOneWidget);

      await _type(tester, 'x');

      expect(find.text('Give your room a name.'), findsNothing);
    });

    testWidgets('and it comes back when the title is emptied again', (
      tester,
    ) async {
      await _open(tester);
      await _type(tester, 'x');
      await tester.tap(_reviewButton());
      await tester.pumpAndSettle();
      // The review page opens; go back to the form.
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(find.text('Give your room a name.'), findsNothing);

      await _type(tester, '   ');
      await tester.tap(_reviewButton());
      await tester.pumpAndSettle();

      expect(find.text('Give your room a name.'), findsOneWidget);
    });

    testWidgets('a close before the start: the button shows the sentence under '
        'the tiles and a line on the tile Closes', (tester) async {
      final page = await _open(tester);
      await _type(tester, 'A name');
      page.notifier.setEnd(DateTime(2026, 10, 25, 20));
      await tester.pump();
      expect(find.text('It must close after it starts.'), findsNothing);

      await tester.tap(_reviewButton());
      await tester.pumpAndSettle();

      expect(find.text('It must close after it starts.'), findsOneWidget);
      final tiles = tester
          .widgetList<RoomTimeTile>(find.byType(RoomTimeTile))
          .toList();
      expect(tiles[0].hasProblem, isFalse);
      expect(tiles[1].hasProblem, isTrue);
      expect(find.byType(CreateRoomReviewPage), findsNothing);
    });

    testWidgets(
      'the rule Location + Time with no place: the sentence is in the '
      'place card, in the error color',
      (tester) async {
        await _open(tester);
        await _type(tester, 'A name');
        await tester.tap(find.text('Location + Time Restricted'));
        await tester.pump();

        await tester.tap(_reviewButton());
        await tester.pumpAndSettle();

        expect(
          find.text('Add your position to use this rule.'),
          findsOneWidget,
        );
        final card = tester.widget<RoomPlaceCard>(find.byType(RoomPlaceCard));
        expect(card.errorText, 'Add your position to use this rule.');
        expect(find.byType(CreateRoomReviewPage), findsNothing);
      },
    );

    testWidgets('the other rules do not need a place', (tester) async {
      await _open(tester);
      await _type(tester, 'A name');
      await tester.tap(find.text('Invited Circle Only'));
      await tester.pump();

      await tester.tap(_reviewButton());
      await tester.pumpAndSettle();

      expect(find.byType(CreateRoomReviewPage), findsOneWidget);
    });

    testWidgets('several problems show together', (tester) async {
      final page = await _open(tester);
      await tester.tap(find.text('Location + Time Restricted'));
      page.notifier.setEnd(DateTime(2026, 10, 25, 20));
      await tester.pump();

      await tester.tap(_reviewButton());
      await tester.pumpAndSettle();

      expect(find.text('Give your room a name.'), findsOneWidget);
      expect(find.text('It must close after it starts.'), findsOneWidget);
      expect(find.text('Add your position to use this rule.'), findsOneWidget);
    });

    testWidgets('once the problems are fixed, the button goes on', (
      tester,
    ) async {
      await _open(tester);
      await tester.tap(find.text('Location + Time Restricted'));
      await tester.pump();
      await tester.tap(_reviewButton());
      await tester.pumpAndSettle();

      await _type(tester, 'A name');
      await tester.tap(find.text('Use my position'));
      await tester.pumpAndSettle();
      expect(find.text('Add your position to use this rule.'), findsNothing);
      await tester.tap(_reviewButton());
      await tester.pumpAndSettle();

      expect(find.byType(CreateRoomReviewPage), findsOneWidget);
    });

    testWidgets('on a short screen the page scrolls to the first problem: the '
        'title', (tester) async {
      await _open(tester, size: const Size(390, 700));
      await tester.drag(find.text('Room Identity'), const Offset(0, -3000));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.text('Room Identity')).top, lessThan(0));

      await tester.tap(_reviewButton());
      await tester.pumpAndSettle();

      final title = tester.getRect(find.text('Session Title'));
      expect(title.top, greaterThan(64));
      expect(title.bottom, lessThan(700));
      expect(find.text('Give your room a name.'), findsOneWidget);
    });

    testWidgets(
      'on a short screen with only a time problem the page scrolls to '
      'the time and the place',
      (tester) async {
        final page = await _open(tester, size: const Size(390, 700));
        await _type(tester, 'A name');
        page.notifier.setEnd(DateTime(2026, 10, 25, 20));
        await tester.pump();
        await tester.drag(find.text('Room Identity'), const Offset(0, -3000));
        await tester.pumpAndSettle();

        await tester.tap(_reviewButton());
        await tester.pumpAndSettle();

        final heading = tester.getRect(find.text('Time & Spatial Anchor'));
        expect(heading.top, greaterThan(64));
        expect(heading.bottom, lessThan(700));
        // It is put high on the screen (about 30 percent down), not left at the bottom.
        expect(heading.top, lessThan(300));
      },
    );
  });

  group('the times', () {
    testWidgets('a tap on Starts opens the calendar, then the clock; the new '
        'start is in the draft, and the close moves with it', (tester) async {
      final page = await _open(tester);

      await tester.tap(find.text('Starts'));
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await tester.tap(find.text('27'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.byType(TimePickerDialog), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(page.draft.start, DateTime(2026, 10, 27, 21));
      expect(page.draft.end, DateTime(2026, 10, 28, 2));
      expect(find.text('Oct 27'), findsOneWidget);
      expect(find.text('+1 Day'), findsOneWidget);
    });

    testWidgets('the calendar of Starts begins today: a day before is not '
        'offered', (tester) async {
      await _open(tester);

      await tester.tap(find.text('Starts'));
      await tester.pumpAndSettle();

      final calendar = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(calendar.firstDate, DateTime(2026, 10, 25));
      expect(calendar.initialDate, DateTime(2026, 10, 25));
    });

    testWidgets(
      'a tap on Closes opens the calendar from the day of the start',
      (tester) async {
        await _open(tester);

        await tester.tap(find.text('Closes'));
        await tester.pumpAndSettle();

        final calendar = tester.widget<DatePickerDialog>(
          find.byType(DatePickerDialog),
        );
        expect(calendar.firstDate, DateTime(2026, 10, 25));
        // The close of the draft is 2:00 AM of the 26th.
        expect(calendar.initialDate, DateTime(2026, 10, 26));
      },
    );

    testWidgets('a new close is in the draft', (tester) async {
      final page = await _open(tester);

      await tester.tap(find.text('Closes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('27'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(page.draft.end, DateTime(2026, 10, 27, 2));
      expect(page.draft.start, DateTime(2026, 10, 25, 21));
    });

    testWidgets('Cancel changes nothing', (tester) async {
      final page = await _open(tester);

      await tester.tap(find.text('Starts'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(page.draft.start, DateTime(2026, 10, 25, 21));
      expect(find.text('It must close after it starts.'), findsNothing);
    });

    testWidgets('the window of the box of the radius follows the new times', (
      tester,
    ) async {
      final page = await _open(tester);
      await tester.tap(find.text('Location + Time Restricted'));
      await tester.pump();
      expect(find.text('9:00 PM – 2:00 AM'), findsOneWidget);

      page.notifier.setStart(DateTime(2026, 10, 26, 18, 30));
      await tester.pump();

      expect(find.text('6:30 PM – 11:30 PM'), findsOneWidget);
    });

    testWidgets('a time that is wrong shows its sentence at once, before the '
        'button', (tester) async {
      final page = await _open(tester);

      // The user changes the close (a real calendar and a real clock): the 25th, at
      // the same hour as the start is not after it.
      await tester.tap(find.text('Closes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('25'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      // The close is the 25th at 2:00 AM, before the start (9:00 PM).
      expect(page.draft.end, DateTime(2026, 10, 25, 2));
      expect(find.text('It must close after it starts.'), findsOneWidget);
    });
  });

  group('the place', () {
    testWidgets('nothing is asked when the page opens', (tester) async {
      final page = await _open(tester);

      expect(page.location.calls, 0);
      expect(find.text('No place yet'), findsOneWidget);
      expect(find.text('Use my position'), findsOneWidget);
    });

    testWidgets('a tap on Use my position reads the position, once: the card '
        'shows it', (tester) async {
      final page = await _open(tester);

      await tester.tap(find.text('Use my position'));
      await tester.pumpAndSettle();

      expect(page.location.calls, 1);
      expect(page.draft.position, _paris);
      expect(find.text('My position'), findsOneWidget);
      expect(find.text('48.8966, 2.3184'), findsOneWidget);
      expect(find.text('No place yet'), findsNothing);
      final card = tester.widget<RoomPlaceCard>(find.byType(RoomPlaceCard));
      expect(card.hasPlace, isTrue);
    });

    testWidgets('then the button says Update, and a tap reads it again', (
      tester,
    ) async {
      final page = await _open(tester);
      await tester.tap(find.text('Use my position'));
      await tester.pumpAndSettle();
      expect(find.text('Use my position'), findsNothing);

      page.location.answer = const GeoPoint(51.5, -0.12);
      await tester.tap(find.text('Update'));
      await tester.pumpAndSettle();

      expect(page.location.calls, 2);
      expect(page.draft.position, const GeoPoint(51.5, -0.12));
      expect(find.text('51.5000, -0.1200'), findsOneWidget);
    });

    testWidgets('while the position is read: a spinner, and a second tap does '
        'nothing', (tester) async {
      final answer = Completer<GeoPoint>();
      final page = await _open(
        tester,
        fakeLocation: FakeLocationService(answer),
      );

      await tester.tap(find.text('Use my position'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.text('Use my position'));
      await tester.pump();
      expect(page.location.calls, 1);

      answer.complete(_paris);
      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('My position'), findsOneWidget);
    });

    testWidgets('the user says no: the sentence of the problem is in the card, '
        'and there is no place', (tester) async {
      final page = await _open(
        tester,
        fakeLocation: FakeLocationService(
          const LocationException(LocationProblem.denied),
        ),
      );

      await tester.tap(find.text('Use my position'));
      await tester.pumpAndSettle();

      expect(
        find.text('This needs your location. Allow it and try again.'),
        findsOneWidget,
      );
      expect(page.draft.position, isNull);
      expect(find.text('No place yet'), findsOneWidget);
    });

    testWidgets('the sentence goes away when the next try works', (
      tester,
    ) async {
      final page = await _open(
        tester,
        fakeLocation: FakeLocationService(
          const LocationException(LocationProblem.servicesOff),
        ),
      );
      await tester.tap(find.text('Use my position'));
      await tester.pumpAndSettle();
      expect(
        find.text('Location is turned off. Turn it on and try again.'),
        findsOneWidget,
      );

      page.location.answer = _paris;
      await tester.tap(find.text('Use my position'));
      await tester.pumpAndSettle();

      expect(
        find.text('Location is turned off. Turn it on and try again.'),
        findsNothing,
      );
      expect(page.draft.position, _paris);
    });

    testWidgets('the sentence of the position wins over the one of the rule', (
      tester,
    ) async {
      await _open(
        tester,
        fakeLocation: FakeLocationService(
          const LocationException(LocationProblem.deniedForever),
        ),
      );
      await tester.tap(find.text('Location + Time Restricted'));
      await tester.tap(_reviewButton());
      await tester.pumpAndSettle();
      expect(find.text('Add your position to use this rule.'), findsOneWidget);

      await tester.tap(find.text('Use my position'));
      await tester.pumpAndSettle();

      expect(find.text('Add your position to use this rule.'), findsNothing);
      expect(find.textContaining('Location is blocked'), findsOneWidget);
    });

    testWidgets(
      'an answer that comes after the page was closed breaks nothing',
      (tester) async {
        final answer = Completer<GeoPoint>();
        final page = await _open(
          tester,
          location: AppRoutes.events,
          fakeLocation: FakeLocationService(answer),
        );
        unawaited(page.router.push<void>(AppRoutes.createRoom));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Use my position'));
        await tester.pump();

        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();
        answer.complete(_paris);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        // The position was not put in the draft: the user left before it came.
        expect(page.draft.position, isNull);
      },
    );

    testWidgets(
      'a problem that comes after the page was closed breaks nothing',
      (tester) async {
        final answer = Completer<GeoPoint>();
        final page = await _open(
          tester,
          location: AppRoutes.events,
          fakeLocation: FakeLocationService(answer),
        );
        unawaited(page.router.push<void>(AppRoutes.createRoom));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Use my position'));
        await tester.pump();

        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();
        answer.completeError(const LocationException(LocationProblem.denied));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      },
    );
  });

  group('a private room has no voting rules', () {
    testWidgets('Private takes the three rules and the radius away, and says '
        'that everyone in the room votes', (tester) async {
      await _open(tester);
      expect(find.byType(RoomRuleCard), findsNWidgets(3));

      await tester.tap(find.text('Private (Invite)'));
      await tester.pump();

      expect(find.byType(RoomRuleCard), findsNothing);
      expect(find.byType(RoomRadiusBox), findsNothing);
      expect(find.text(privateRoomVotingText), findsOneWidget);
      expect(find.text('Democratic Voting Rules'), findsOneWidget);
      expect(find.text('Public (Nearby)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Public brings the rules back, with the one that was chosen', (
      tester,
    ) async {
      await _open(tester);
      await tester.tap(find.text('Invited Circle Only'));
      await tester.tap(find.text('Private (Invite)'));
      await tester.pump();

      await tester.tap(find.text('Public (Nearby)'));
      await tester.pump();

      expect(find.byType(RoomRuleCard), findsNWidgets(3));
      expect(find.text(privateRoomVotingText), findsNothing);
      final selected = tester
          .widgetList<RoomRuleCard>(find.byType(RoomRuleCard))
          .where((card) => card.selected)
          .single;
      expect(selected.title, 'Invited Circle Only');
    });

    testWidgets('the page ends with the button 32 under the sentence', (
      tester,
    ) async {
      await _open(tester);
      await tester.tap(find.text('Private (Invite)'));
      await tester.pump();

      final sentence = tester.getRect(find.text(privateRoomVotingText));
      final footer = tester.getRect(find.byType(CreateRoomFooter));
      expect(footer.top - sentence.bottom, 32);
    });

    testWidgets(
      'the place is only optional: its sentence no longer talks about '
      'the votes',
      (tester) async {
        await _open(tester);
        expect(
          find.text('Add your position to keep the votes inside the venue.'),
          findsOneWidget,
        );

        await tester.tap(find.text('Private (Invite)'));
        await tester.pump();

        expect(
          find.text('Add your position to keep the votes inside the venue.'),
          findsNothing,
        );
        expect(
          find.text('Optional. Add your position to give the room a place.'),
          findsOneWidget,
        );
      },
    );

    testWidgets('Location + Time was chosen, then Private: no place is asked '
        'for, and the review page opens', (tester) async {
      await _open(tester);
      await _type(tester, 'A private night');
      await tester.tap(find.text('Location + Time Restricted'));
      await tester.tap(find.text('Private (Invite)'));
      await tester.pump();

      await tester.tap(_reviewButton());
      await tester.pumpAndSettle();

      expect(find.byType(CreateRoomReviewPage), findsOneWidget);
      expect(find.text('Add your position to use this rule.'), findsNothing);
      expect(find.text('Everyone in the room'), findsOneWidget);
      expect(find.textContaining('m Perimeter'), findsNothing);
    });
  });
}
