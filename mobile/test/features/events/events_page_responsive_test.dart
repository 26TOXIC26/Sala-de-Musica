import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_layout.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/core/location/distance.dart';
import 'package:app/core/location/location_service.dart';
import 'package:app/features/events/event_cover_placeholder.dart';
import 'package:app/features/events/event_filter_bar.dart';
import 'package:app/features/events/events_intro.dart';
import 'package:app/features/events/events_page.dart';
import 'package:app/features/events/invitation_card.dart';
import 'package:app/features/events/live_near_you_card.dart';
import 'package:app/features/events/popular_event_card.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/app_header.dart';
import 'package:app/shared/widgets/app_text_field.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/fake_auth_backend.dart';
import '../../helpers/fake_location_service.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The Events tab on every size of window (bonus VI.1). A phone keeps the Figma frame
// (`events_page_test.dart` checks it at 390); a wider page keeps its content in the
// middle (at most AppLayout.wideMaxWidth), puts the search box in the line of the
// title when there is room, lays the live card down, and puts the cards in columns.
// Inside the tabs the page is the window minus the side bar: a rail of 88 below 1200,
// the wide side bar of 248 from 1200 on (when the window is not low).

/// The point 111 meters to the north of the seed venue: every event is nearby.
const _closeBy = GeoPoint(48.8976, 2.3184);

FakeAuthBackend _backend({int invitations = 1}) {
  return FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken
    ..events = [
      sampleEvent(),
      sampleEvent(id: 'e2', title: 'Sunset Vinyl Session'),
      sampleEvent(id: 'e3', title: 'Lo-fi Study Room'),
      sampleEvent(id: 'e4', title: 'Jazz Brunch'),
    ]
    ..invitations = [
      for (var i = 0; i < invitations; i++)
        sampleEvent(
          id: 'i$i',
          title: 'Invitation $i',
          creatorName: 'Finn Park',
          isPublic: false,
        ),
    ];
}

/// Opens the Events tab in a window of [size]; with [nearby] the chip *Nearby* is
/// turned on, so *Live Near You* shows.
Future<void> _open(
  WidgetTester tester,
  Size size, {
  bool nearby = false,
  int invitations = 1,
}) async {
  await pumpApp(
    tester,
    location: AppRoutes.events,
    adapter: _backend(invitations: invitations).adapter,
    window: size,
    settleTime: const Duration(milliseconds: 100),
    overrides: [
      clockProvider.overrideWithValue(() => DateTime(2026, 10, 25, 20)),
      locationServiceProvider.overrideWithValue(FakeLocationService(_closeBy)),
    ],
  );
  if (nearby) {
    await tester.tap(_chip('Nearby'));
    await tester.pumpAndSettle();
  }
}

/// The word [label] on a chip of the row.
Finder _chip(String label) => find.descendant(
  of: find.byType(EventFilterBar),
  matching: find.text(label),
);

Rect _rect(WidgetTester tester, Finder finder) => tester.getRect(finder);

/// The left edge and the width of the content of a wide page of [pageWidth] that
/// starts at [pageLeft] (beside the side bar).
({double left, double width}) _content(double pageLeft, double pageWidth) {
  final side = AppLayout.sideInset(pageWidth, maxWidth: AppLayout.wideMaxWidth);
  return (left: pageLeft + side, width: pageWidth - 2 * side);
}

void main() {
  setUpAll(loadAppFonts);

  group('a phone keeps the Figma frame', () {
    testWidgets('320 x 568: 20 on the sides, the search under the title, the '
        'chips in a row that scrolls, one card per line', (tester) async {
      await _open(tester, const Size(320, 568));

      expect(
        _rect(tester, find.byType(AppHeader)),
        const Rect.fromLTWH(0, 0, 320, 64),
      );
      expect(
        _rect(tester, find.byType(EventsIntro)),
        const Rect.fromLTWH(20, 64, 280, 66),
      );
      expect(
        _rect(tester, find.byType(AppTextField)),
        const Rect.fromLTWH(20, 146, 280, 48),
      );
      expect(
        find.descendant(
          of: find.byType(EventFilterBar),
          matching: find.byType(ListView),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(EventFilterBar),
          matching: find.byType(Wrap),
        ),
        findsNothing,
      );
      await tester.drag(find.text('Discover Events'), const Offset(0, -300));
      await tester.pumpAndSettle();
      final cards = find.byType(PopularEventCard);
      expect(_rect(tester, cards.at(0)).left, 20);
      expect(_rect(tester, cards.at(0)).width, 280);
      expect(
        _rect(tester, cards.at(1)).top - _rect(tester, cards.at(0)).bottom,
        8,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('a mouse can drag the row of chips of a phone', (tester) async {
      await _open(tester, const Size(390, 844));

      expect(tester.getRect(_chip('Invite-only')).right, greaterThan(390));
      await tester.drag(
        _chip('Starting soon'),
        const Offset(-200, 0),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();

      // The end of the row, 20 from the edge, like a finger does.
      expect(tester.getRect(_chip('Invite-only')).right, lessThan(390 - 20));
    });
  });

  group('a tablet held upright (768 x 1024)', () {
    // The rail takes 88: the page is 680 wide, its content 616 (32 on the sides).
    final content = _content(AppLayout.railWidth, 768 - AppLayout.railWidth);

    testWidgets('the content keeps 32 on the sides; the search box stays under '
        'the title (no room beside it)', (tester) async {
      await _open(tester, const Size(768, 1024));

      expect(content.left, 120);
      expect(content.width, 616);
      expect(
        _rect(tester, find.byType(EventsIntro)),
        Rect.fromLTWH(content.left, 64, content.width, 66),
      );
      expect(
        _rect(tester, find.byType(AppTextField)),
        Rect.fromLTWH(content.left, 146, content.width, 48),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('the header lines up with the content', (tester) async {
      await _open(tester, const Size(768, 1024));

      final header = _rect(tester, find.byType(AppHeader));
      expect(header.left, AppLayout.railWidth);
      expect(header.width, 768 - AppLayout.railWidth);
      // The avatar of the user ends at the right edge of the content.
      final actions = find.descendant(
        of: find.byType(AppHeader),
        matching: find.byType(Row),
      );
      expect(tester.getRect(actions.first).right, content.left + content.width);
    });

    testWidgets('the chips stand in one line from the left of the content, '
        'nothing to scroll', (tester) async {
      await _open(tester, const Size(768, 1024));

      expect(
        find.descendant(
          of: find.byType(EventFilterBar),
          matching: find.byType(Wrap),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(EventFilterBar),
          matching: find.byType(ListView),
        ),
        findsNothing,
      );
      final live = _rect(tester, _chip('Live now'));
      final last = _rect(tester, _chip('Invite-only'));
      expect(live.top, last.top, reason: 'one line');
      expect(last.right, lessThan(content.left + content.width));
      expect(tester.getSize(find.byType(EventFilterBar)).height, 36);
    });

    testWidgets('the cards of Popular Tonight go two by two', (tester) async {
      await _open(tester, const Size(768, 1024));

      final cards = find.byType(PopularEventCard);
      final first = _rect(tester, cards.at(0));
      final second = _rect(tester, cards.at(1));
      final third = _rect(tester, cards.at(2));
      final width = (content.width - AppLayout.columnGap) / 2;
      expect(first.left, content.left);
      expect(first.width, width);
      expect(second.top, first.top);
      expect(second.left, first.right + AppLayout.columnGap);
      expect(third.left, content.left);
      expect(third.top, greaterThan(first.bottom));
    });

    testWidgets('the live card lies down: the photo on the left, 200 high', (
      tester,
    ) async {
      await _open(tester, const Size(768, 1024), nearby: true);

      final card = _rect(tester, find.byType(LiveNearYouCard));
      expect(card.left, content.left);
      expect(card.width, content.width);
      expect(card.height, 200);
      final photo = _rect(tester, find.byType(EventCoverPlaceholder).first);
      expect(photo.left, card.left);
      expect(photo.height, card.height);
      expect(photo.width, closeTo(content.width * 0.4, 0.01));
      // The invitations come under it (the content is too narrow for both).
      final invitation = _rect(tester, find.byType(InvitationCard));
      expect(invitation.top, greaterThan(card.bottom));
      expect(tester.takeException(), isNull);
    });
  });

  group('a small window of a computer (1024 x 768)', () {
    // The rail takes 88: the page is 936 wide, its content 856 (40 on the sides).
    final content = _content(AppLayout.railWidth, 1024 - AppLayout.railWidth);

    testWidgets('the search box is in the line of the title, 400 wide, before '
        'the radar button', (tester) async {
      await _open(tester, const Size(1024, 768));

      expect(content.width, 856);
      final intro = _rect(tester, find.byType(EventsIntro));
      final search = _rect(tester, find.byType(AppTextField));
      expect(intro, Rect.fromLTWH(content.left, 64, content.width, 66));
      expect(search.width, EventsPage.searchMaxWidth);
      expect(search.center.dy, intro.center.dy);
      expect(
        search.right,
        intro.right - EventsIntro.searchGapAfter - EventsIntro.radarSize,
      );
      // The chips come right under the line of the title.
      expect(
        tester.getRect(find.byType(EventFilterBar)).top,
        intro.bottom + 16,
      );
    });

    testWidgets(
      'the live card takes the whole width; the invitations go two by '
      'two under it',
      (tester) async {
        await _open(
          tester,
          const Size(1024, 768),
          nearby: true,
          invitations: 3,
        );

        final card = _rect(tester, find.byType(LiveNearYouCard));
        expect(card.width, content.width);
        expect(card.height, 200);
        final invitations = find.byType(InvitationCard);
        final first = _rect(tester, invitations.at(0));
        final second = _rect(tester, invitations.at(1));
        expect(first.top, greaterThan(card.bottom));
        expect(second.top, first.top);
        expect(first.width, (content.width - AppLayout.columnGap) / 2);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('the button Create Room on a wide page', () {
    Finder button() => find.widgetWithText(PrimaryButton, 'Create Room');

    testWidgets('a tablet (768 x 1024): at the right edge of the content, 16 '
        'above the bottom', (tester) async {
      await _open(tester, const Size(768, 1024));

      final content = _content(AppLayout.railWidth, 768 - AppLayout.railWidth);
      final rect = _rect(tester, button());
      expect(rect.size, const Size(188, 52));
      expect(rect.right, content.left + content.width);
      expect(rect.bottom, 1024 - 16);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a computer (1440 x 900): at the right edge of the content, '
        'not of the window', (tester) async {
      await _open(tester, const Size(1440, 900));

      final content = _content(
        AppLayout.sideBarWidth,
        1440 - AppLayout.sideBarWidth,
      );
      final rect = _rect(tester, button());
      expect(rect.right, content.left + content.width);
      expect(rect.right, lessThan(1440));
      expect(rect.bottom, 900 - 16);
    });

    testWidgets('the last card of the list is never under the button', (
      tester,
    ) async {
      await _open(tester, const Size(768, 1024));

      await tester.drag(find.text('Discover Events'), const Offset(0, -3000));
      await tester.pumpAndSettle();

      final last = _rect(tester, find.byType(PopularEventCard).last);
      expect(last.bottom, lessThanOrEqualTo(_rect(tester, button()).top - 8));
    });
  });

  group('a computer (1440 x 900)', () {
    // The wide side bar takes 248: the page is 1192 wide (an expanded page: 40 on
    // the sides), its content 1112.
    final content = _content(
      AppLayout.sideBarWidth,
      1440 - AppLayout.sideBarWidth,
    );

    testWidgets(
      'Your Invitations stand beside the live card (3 shares and 2)',
      (tester) async {
        await _open(tester, const Size(1440, 900), nearby: true);

        expect(content.width, 1112);
        final live = _rect(tester, find.byType(LiveNearYouCard));
        final invitation = _rect(tester, find.byType(InvitationCard));
        final shares = (content.width - AppLayout.columnGap) / 5;
        expect(live.left, content.left);
        expect(live.width, closeTo(shares * 3, 0.01));
        expect(invitation.top, live.top);
        expect(
          invitation.left,
          closeTo(live.right + AppLayout.columnGap, 0.01),
        );
        expect(invitation.width, closeTo(shares * 2, 0.01));
        expect(invitation.right, closeTo(content.left + content.width, 0.01));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('the cards of Popular Tonight go three by three', (
      tester,
    ) async {
      await _open(tester, const Size(1440, 900));

      final cards = find.byType(PopularEventCard);
      final width = (content.width - 2 * AppLayout.columnGap) / 3;
      for (var i = 0; i < 3; i++) {
        final card = _rect(tester, cards.at(i));
        expect(card.top, _rect(tester, cards.at(0)).top, reason: 'card $i');
        expect(card.width, closeTo(width, 0.01), reason: 'card $i');
      }
      expect(_rect(tester, cards.at(3)).left, content.left);
      expect(tester.takeException(), isNull);
    });

    testWidgets('one invitation alone takes one column, not the whole width', (
      tester,
    ) async {
      await _open(tester, const Size(1440, 900));

      final invitation = _rect(tester, find.byType(InvitationCard));
      expect(invitation.left, content.left);
      expect(
        invitation.width,
        closeTo((content.width - 2 * AppLayout.columnGap) / 3, 0.01),
      );
    });
  });

  group('a big screen (1920 x 1080)', () {
    testWidgets('the content is AppLayout.wideMaxWidth wide, in the middle of '
        'the page; the header lines up with it', (tester) async {
      await _open(tester, const Size(1920, 1080), nearby: true);

      final content = _content(
        AppLayout.sideBarWidth,
        1920 - AppLayout.sideBarWidth,
      );
      expect(content.width, AppLayout.wideMaxWidth);
      expect(
        _rect(tester, find.byType(EventsIntro)),
        Rect.fromLTWH(content.left, 64, content.width, 66),
      );
      // The side bar shows the name of the app: the header shows the page name,
      // at the left edge of the content.
      final title = find.descendant(
        of: find.byType(AppHeader),
        matching: find.text('Events'),
      );
      expect(tester.getTopLeft(title).dx, content.left);
      final live = _rect(tester, find.byType(LiveNearYouCard));
      expect(live.left, content.left);
      expect(
        _rect(tester, find.byType(InvitationCard)).right,
        content.left + content.width,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('a phone held sideways (844 x 390)', () {
    // The rail takes 88: the page is 756 wide, its content 692.
    final content = _content(AppLayout.railWidth, 844 - AppLayout.railWidth);

    testWidgets('the search box goes in the line of the title (the list starts '
        'higher), and the page scrolls to its end without a problem', (
      tester,
    ) async {
      await _open(tester, const Size(844, 390), nearby: true);

      expect(content.width, 692);
      final intro = _rect(tester, find.byType(EventsIntro));
      final search = _rect(tester, find.byType(AppTextField));
      expect(search.center.dy, intro.center.dy);
      expect(
        search.width,
        content.width -
            EventsIntro.textsMaxWidth -
            EventsIntro.searchGapBefore -
            EventsIntro.searchGapAfter -
            EventsIntro.radarSize,
      );
      expect(_rect(tester, find.byType(LiveNearYouCard)).height, 200);

      await tester.drag(find.text('Discover Events'), const Offset(0, -3000));
      await tester.pumpAndSettle();
      final last = _rect(tester, find.byType(PopularEventCard).last);
      expect(last.bottom, 390 - 24 - EventsPage.createButtonRoom);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a phone turned sideways while typing keeps the search box and '
        'its keyboard', (tester) async {
      await _open(tester, const Size(390, 844));
      await tester.tap(find.byType(EditableText));
      await tester.enterText(find.byType(EditableText), 'jazz');
      await tester.pump();

      tester.view.physicalSize = const Size(844, 390);
      await tester.pumpAndSettle();

      final field = tester.widget<EditableText>(find.byType(EditableText));
      expect(field.focusNode.hasFocus, isTrue);
      expect(field.controller.text, 'jazz');
      // It is now in the line of the title.
      expect(
        _rect(tester, find.byType(AppTextField)).center.dy,
        _rect(tester, find.byType(EventsIntro)).center.dy,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('the parts on a wide space', () {
    /// A test window wide enough for the widest card.
    void wideWindow(WidgetTester tester) {
      tester.view.physicalSize = const Size(1400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
    }

    testWidgets('the live card of 350 stands (Figma), from 600 it lies down', (
      tester,
    ) async {
      wideWindow(tester);
      const card = LiveNearYouCard(title: 'Night', hostName: 'Maya Lin');
      await tester.pumpWidget(cardPage(card));
      expect(tester.getSize(find.byType(LiveNearYouCard)).height, 312);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: const Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: LiveNearYouCard.wideMinWidth + 300,
                child: card,
              ),
            ),
          ),
        ),
      );
      expect(tester.getSize(find.byType(LiveNearYouCard)).height, 200);
      // The photo is on the left and as high as the card; the buttons do not cross
      // the whole card.
      final photo = tester.getRect(find.byType(EventCoverPlaceholder));
      expect(photo.topLeft, Offset.zero);
      expect(photo.size, const Size(360, 200));
      final join = find.ancestor(
        of: find.text('Join Room'),
        matching: find.byType(InkWell),
      );
      expect(tester.getRect(join).left, 360 + 24);
      expect(tester.getSize(join).width, 360 - 8 - 48);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'a very wide live card (alone on a big screen) puts its buttons '
      'on the right of the texts: no empty half',
      (tester) async {
        wideWindow(tester);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            home: const Scaffold(
              body: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: AppLayout.wideMaxWidth,
                  child: LiveNearYouCard(title: 'Night', hostName: 'Maya Lin'),
                ),
              ),
            ),
          ),
        );

        final join = tester.getRect(
          find.ancestor(
            of: find.text('Join Room'),
            matching: find.byType(InkWell),
          ),
        );
        final title = tester.getRect(find.text('Night'));
        expect(join.left, greaterThan(title.right));
        // The speaker button ends 24 from the right edge of the card.
        final speaker = tester.getRect(find.bySemanticsLabel('Preview track'));
        expect(speaker.right, AppLayout.wideMaxWidth - 24);
        expect(tester.getSize(find.byType(LiveNearYouCard)).height, 200);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('the photo of the card lying down keeps a width between 240 '
        'and 400', (tester) async {
      wideWindow(tester);
      Future<double> photoWidthAt(double width) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            home: Scaffold(
              body: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: width,
                  child: const LiveNearYouCard(
                    title: 'Night',
                    hostName: 'Maya',
                  ),
                ),
              ),
            ),
          ),
        );
        return tester.getSize(find.byType(EventCoverPlaceholder)).width;
      }

      expect(await photoWidthAt(600), 240);
      expect(await photoWidthAt(1240), 400);
    });

    testWidgets('the chips of a wide space are in lines; they go on a second '
        'line when there is no room', (tester) async {
      Future<void> bar(double width) {
        return tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            home: Scaffold(
              body: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: width,
                  child: EventFilterBar(
                    selected: const {},
                    onToggle: (_) {},
                    padding: 32,
                  ),
                ),
              ),
            ),
          ),
        );
      }

      await bar(AppLayout.mediumWidth);
      expect(find.byType(Wrap), findsOneWidget);
      // The first chip starts at the side space of the page, 2 under the top (a
      // line is 36 high, like the row of a phone).
      expect(
        tester.getTopLeft(
          find.ancestor(of: _chip('Live now'), matching: find.byType(InkWell)),
        ),
        const Offset(32, 2),
      );

      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await bar(AppLayout.mediumWidth);
      expect(
        tester.getTopLeft(_chip('Invite-only')).dy,
        greaterThan(tester.getTopLeft(_chip('Live now')).dy),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('the banner of a problem', () {
    /// Opens the page in a window of [size] while the server is off.
    Future<void> openWhileServerIsOff(WidgetTester tester, Size size) {
      final backend = _backend()
        ..eventsAnswer = (options) async {
          throw DioException.connectionError(
            requestOptions: options,
            reason: 'The server is off (a fake, for the test).',
          );
        };
      return pumpApp(
        tester,
        location: AppRoutes.events,
        adapter: backend.adapter,
        window: size,
        settleTime: const Duration(milliseconds: 100),
      );
    }

    testWidgets('on a wide page it is as wide as a form, in the middle of the '
        'content', (tester) async {
      await openWhileServerIsOff(tester, const Size(1024, 768));

      // The rail takes AppLayout.railWidth on the left of the page.
      const pageLeft = AppLayout.railWidth;
      const pageWidth = 1024 - AppLayout.railWidth;
      final banner = _rect(tester, find.byType(AppBanner));
      expect(banner.width, AppLayout.formMaxWidth);
      expect(banner.center.dx, pageLeft + pageWidth / 2);
      expect(find.text('Try again'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('on a phone it keeps the width of the page', (tester) async {
      await openWhileServerIsOff(tester, const Size(390, 844));

      final banner = _rect(tester, find.byType(AppBanner));
      expect(banner.left, 20);
      expect(banner.width, 350);
    });
  });
}
