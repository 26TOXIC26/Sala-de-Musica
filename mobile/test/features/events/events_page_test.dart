import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/features/events/event_filter_bar.dart';
import 'package:app/features/events/events_intro.dart';
import 'package:app/features/events/events_page.dart';
import 'package:app/features/events/events_section_header.dart';
import 'package:app/features/events/invitation_card.dart';
import 'package:app/features/events/live_near_you_card.dart';
import 'package:app/features/events/popular_event_card.dart';
import 'package:app/features/profile/my_avatar.dart';
import 'package:app/shared/widgets/app_bottom_bar.dart';
import 'package:app/shared/widgets/app_header.dart';
import 'package:app/shared/widgets/app_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The top of the Events tab (mini phase 4.4): the header, the title with the radar
// button, the search box and the filter chips. The numbers come from the Figma frame
// "Music Room — Events Discovery" (`1:502`), 390 wide. The cards under the chips are
// made in 4.5 and 4.6.

/// Opens the Events tab in a window of the size of the Figma frame.
Future<void> _open(
  WidgetTester tester, {
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final backend = FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken;
  await pumpApp(
    tester,
    location: AppRoutes.events,
    adapter: backend.adapter,
    settleTime: const Duration(milliseconds: 100),
  );
}

/// The word [label] on a chip of the row (the cards have words like *Public* too).
Finder _word(String label) {
  return find.descendant(
    of: find.byType(EventFilterBar),
    matching: find.text(label),
  );
}

/// The chip with the word [label].
Finder _chip(String label) {
  return find.ancestor(of: _word(label), matching: find.byType(Material)).first;
}

Color _chipColor(WidgetTester tester, String label) {
  return tester.widget<Material>(_chip(label)).color!;
}

void main() {
  setUpAll(loadAppFonts);

  group('the places', () {
    testWidgets('the tab is the Events tab of the bottom bar', (tester) async {
      await _open(tester);

      expect(find.byType(EventsPage), findsOneWidget);
      expect(find.byType(AppBottomBar), findsOneWidget);
    });

    testWidgets('the header is 64 high: "Events" under "Music Room", and the '
        'photo of the user on the right', (tester) async {
      await _open(tester);

      expect(
        tester.getRect(find.byType(AppHeader)),
        const Rect.fromLTWH(0, 0, 390, 64),
      );
      final subtitle = tester.getRect(
        find.descendant(
          of: find.byType(AppHeader),
          matching: find.text('Events'),
        ),
      );
      expect(subtitle.topLeft, const Offset(20, 36));
      expect(subtitle.height, 16);
      expect(
        tester.getRect(find.byType(MyAvatar)),
        const Rect.fromLTWH(338, 16, 32, 32),
      );
    });

    testWidgets('the title block is under the header, 20 from the sides', (
      tester,
    ) async {
      await _open(tester);

      expect(
        tester.getRect(find.byType(EventsIntro)),
        const Rect.fromLTWH(20, 64, 350, 66),
      );
      final title = tester.getRect(find.text('Discover Events'));
      expect(title.topLeft, const Offset(20, 64));
      expect(title.height, 30);
      final sentence = tester.getRect(
        find.text('Live social rooms, proximity beats, and shared queues'),
      );
      expect(sentence.topLeft, const Offset(20, 94));
      expect(sentence.height, 36);
    });

    testWidgets('the radar button is 40 x 40 at the right edge, in the middle '
        'of the title block', (tester) async {
      await _open(tester);

      expect(
        tester.getRect(
          find.descendant(
            of: find.byType(EventsIntro),
            matching: find.byType(InkWell),
          ),
        ),
        const Rect.fromLTWH(330, 77, 40, 40),
      );
    });

    testWidgets('the search box is 16 under the title block: 350 x 48', (
      tester,
    ) async {
      await _open(tester);

      expect(
        tester.getRect(find.byType(AppTextField)),
        const Rect.fromLTWH(20, 146, 350, 48),
      );
      expect(find.text('Search events, hosts, styles...'), findsOneWidget);
      // The magnifier of the search boxes of the app, before the text.
      final icon = find.descendant(
        of: find.byType(AppTextField),
        matching: find.byType(SvgPicture),
      );
      expect(
        (tester.widget<SvgPicture>(icon).bytesLoader as SvgAssetLoader)
            .assetName,
        'assets/icons/search.svg',
      );
    });

    testWidgets('the chips are 16 under the search box: the row is 36 high, '
        'the chips are 32 high', (tester) async {
      await _open(tester);

      expect(
        tester.getRect(find.byType(EventFilterBar)),
        const Rect.fromLTWH(0, 210, 390, 36),
      );
      final live = tester.getRect(_chip('Live now'));
      expect(live.left, 20);
      expect(live.top, 212);
      expect(live.height, 32);
      final nearby = tester.getRect(_chip('Nearby'));
      expect(nearby.left - live.right, 6);
      expect(nearby.top, 212);
    });

    testWidgets('the last chip is cut by the edge of the screen', (
      tester,
    ) async {
      await _open(tester);

      expect(tester.getRect(_chip('Invite-only')).right, greaterThan(390));
    });
  });

  group('what the user can do', () {
    testWidgets('Live now is on at the start, the others are off', (
      tester,
    ) async {
      await _open(tester);

      expect(_chipColor(tester, 'Live now'), AppColors.actionPrimary);
      expect(_chipColor(tester, 'Nearby'), AppColors.surfaceCard);
      expect(_chipColor(tester, 'Public'), AppColors.surfaceCard);
    });

    testWidgets('a tap on a chip turns it on, a second tap turns it off', (
      tester,
    ) async {
      await _open(tester);

      await tester.tap(_word('Public'));
      await tester.pump();
      expect(_chipColor(tester, 'Public'), AppColors.actionPrimary);

      await tester.tap(_word('Public'));
      await tester.pump();
      expect(_chipColor(tester, 'Public'), AppColors.surfaceCard);
    });

    testWidgets('several chips can be on together; each one alone', (
      tester,
    ) async {
      await _open(tester);

      await tester.tap(_word('Nearby'));
      await tester.tap(_word('Starting soon'));
      await tester.pump();

      expect(_chipColor(tester, 'Live now'), AppColors.actionPrimary);
      expect(_chipColor(tester, 'Nearby'), AppColors.actionPrimary);
      expect(_chipColor(tester, 'Starting soon'), AppColors.actionPrimary);
      expect(_chipColor(tester, 'Public'), AppColors.surfaceCard);

      // Live now goes off and the others stay on.
      await tester.tap(_word('Live now'));
      await tester.pump();
      expect(_chipColor(tester, 'Live now'), AppColors.surfaceCard);
      expect(_chipColor(tester, 'Nearby'), AppColors.actionPrimary);
    });

    testWidgets('the chips scroll sideways and the last one can be tapped', (
      tester,
    ) async {
      await _open(tester);

      await tester.drag(find.byType(EventFilterBar), const Offset(-300, 0));
      await tester.pumpAndSettle();
      expect(tester.getRect(_chip('Invite-only')).right, 370);

      await tester.tap(_word('Invite-only'));
      await tester.pump();
      expect(_chipColor(tester, 'Invite-only'), AppColors.actionPrimary);
    });

    testWidgets('the search box takes a text, and the x empties it', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _open(tester);

      expect(find.bySemanticsLabel('Clear'), findsNothing);
      await tester.enterText(find.byType(EditableText), 'jazz');
      await tester.pump();
      expect(find.text('jazz'), findsOneWidget);
      expect(find.bySemanticsLabel('Clear'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Clear'));
      await tester.pump();
      expect(find.text('jazz'), findsNothing);
      expect(find.bySemanticsLabel('Clear'), findsNothing);
      handle.dispose();
    });

    testWidgets('the radar button does nothing yet, and does not fail', (
      tester,
    ) async {
      await _open(tester);

      await tester.tap(
        find.descendant(
          of: find.byType(EventsIntro),
          matching: find.byType(InkWell),
        ),
      );
      await tester.pump();

      expect(find.byType(EventsPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a short window scrolls the page, without any overflow', (
      tester,
    ) async {
      await _open(tester, size: const Size(390, 200));

      // The header is fixed; under it the page scrolls.
      await tester.drag(find.text('Discover Events'), const Offset(0, -80));
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(
        tester.getRect(find.byType(AppHeader)),
        const Rect.fromLTWH(0, 0, 390, 64),
      );
      expect(tester.getTopLeft(find.text('Discover Events')).dy, lessThan(64));
    });
  });

  group('the room around it', () {
    testWidgets('a header under the status bar of the phone', (tester) async {
      tester.view.padding = const FakeViewPadding(top: 47);
      addTearDown(tester.view.resetPadding);
      await _open(tester);

      expect(tester.getTopLeft(find.byType(AppHeader)).dy, 47);
      expect(tester.getTopLeft(find.byType(EventsIntro)).dy, 47 + 64);
    });

    testWidgets('on a short screen the end of the page is 24 above the bottom '
        'bar', (tester) async {
      await _open(tester, size: const Size(390, 300));
      final bar = tester.getRect(find.byType(AppBottomBar));
      final last = find.byType(PopularEventCard).last;

      // Before the scroll the last card is far under the bar...
      expect(tester.getRect(last).bottom, greaterThan(bar.bottom));
      await tester.drag(find.text('Discover Events'), const Offset(0, -3000));
      await tester.pumpAndSettle();

      // ...at the end of the page there are 24 pixels between it and the bar.
      expect(bar.top - tester.getRect(last).bottom, closeTo(24, 0.5));
    });
  });

  group('the sections (fake data for now)', () {
    // A window that is tall enough to show the whole page: nothing scrolls, so the
    // places are the places of the page.
    Future<void> openTall(WidgetTester tester) =>
        _open(tester, size: const Size(390, 1700));

    testWidgets('three sections, 24 apart, in the order of Figma', (
      tester,
    ) async {
      await openTall(tester);

      final headers = find.byType(EventsSectionHeader);
      expect(headers, findsNWidgets(3));
      expect(
        tester.getRect(headers.at(0)),
        const Rect.fromLTWH(20, 270, 350, 24),
      );
      expect(
        tester.getRect(headers.at(1)),
        const Rect.fromLTWH(20, 706, 350, 24),
      );
      expect(
        tester.getRect(headers.at(2)),
        const Rect.fromLTWH(20, 907.5, 350, 24),
      );
      expect(
        [
          for (final header in headers.evaluate())
            (header.widget as EventsSectionHeader).title,
        ],
        ['Live Near You', 'Your Invitations', 'Popular Tonight'],
      );
    });

    testWidgets('the first section is 24 under the chips', (tester) async {
      await openTall(tester);

      expect(
        tester.getRect(find.byType(EventsSectionHeader).first).top -
            tester.getRect(find.byType(EventFilterBar)).bottom,
        24,
      );
    });

    testWidgets('the cards are 8 under their headers, 20 from the sides', (
      tester,
    ) async {
      await openTall(tester);

      expect(
        tester.getRect(find.byType(LiveNearYouCard)),
        const Rect.fromLTWH(20, 302, 350, 380),
      );
      expect(
        tester.getRect(find.byType(InvitationCard)),
        const Rect.fromLTWH(20, 738, 350, 145.5),
      );
      final popular = find.byType(PopularEventCard);
      expect(popular, findsNWidgets(2));
      expect(
        tester.getRect(popular.at(0)),
        const Rect.fromLTWH(20, 939.5, 350, 146),
      );
      // 8 between the two cards of Popular Tonight.
      expect(
        tester.getRect(popular.at(1)),
        const Rect.fromLTWH(20, 1093.5, 350, 146),
      );
    });

    testWidgets('Live Near You: the green arrow, "Radar active" in cyan, and '
        'the fake event', (tester) async {
      await openTall(tester);

      final header = tester.widget<EventsSectionHeader>(
        find.byType(EventsSectionHeader).first,
      );
      expect(header.leadingIconAsset, 'assets/icons/navigation_13.svg');
      expect(header.label, 'Radar active');
      expect(header.labelColor, AppColors.actionPrimary);
      expect(find.text('Sunday Rooftop Session'), findsOneWidget);
      expect(find.text('Maya Lin hosting'), findsOneWidget);
      expect(find.text('Live now · 120 m away'), findsOneWidget);
      expect(find.text('Daylight — Harry Styles'), findsOneWidget);
    });

    testWidgets('Your Invitations: "1 pending" in the soft color, and the '
        'fake invitation', (tester) async {
      await openTall(tester);

      final header = tester.widget<EventsSectionHeader>(
        find.byType(EventsSectionHeader).at(1),
      );
      expect(header.label, '1 pending');
      expect(header.labelColor, AppColors.textSoft);
      expect(header.leadingIconAsset, isNull);
      expect(find.text('Julian invited you'), findsOneWidget);
      expect(find.text('“Midnight Grooves”'), findsOneWidget);
      expect(find.text('Tonight at 10:00 PM'), findsOneWidget);
    });

    testWidgets('Popular Tonight: "See all" in cyan with an arrow, and the two '
        'fake events', (tester) async {
      await openTall(tester);

      final header = tester.widget<EventsSectionHeader>(
        find.byType(EventsSectionHeader).at(2),
      );
      expect(header.label, 'See all');
      expect(header.labelColor, AppColors.actionPrimary);
      expect(header.showChevron, isTrue);
      final popular = find.byType(PopularEventCard);
      Finder inCard(int index, Finder what) =>
          find.descendant(of: popular.at(index), matching: what);
      // The first one is public and starts soon, the second one is invite-only.
      expect(
        inCard(0, find.text('Warehouse Dub & Deep House')),
        findsOneWidget,
      );
      expect(inCard(0, find.text('Devon Vance')), findsOneWidget);
      expect(inCard(0, find.text('Public')), findsOneWidget);
      expect(inCard(0, find.text('Invite-only')), findsNothing);
      expect(inCard(0, find.text('Starts in 40m')), findsOneWidget);
      expect(
        inCard(0, find.text('Up next: Bicep — Glue', findRichText: true)),
        findsOneWidget,
      );
      expect(inCard(1, find.text('Golden Hour Vinyl Club')), findsOneWidget);
      expect(inCard(1, find.text('Elena Rostova')), findsOneWidget);
      expect(inCard(1, find.text('Invite-only')), findsOneWidget);
      expect(inCard(1, find.text('Public')), findsNothing);
      expect(
        inCard(
          1,
          find.text("Theme: '70s Japanese City Pop", findRichText: true),
        ),
        findsOneWidget,
      );
    });

    testWidgets('what the API has no data for is not drawn', (tester) async {
      await openTall(tester);

      for (final hidden in [
        'Lossless',
        '34',
        'RSVP',
        'Request Invite',
        'Verified Members',
        'Curated queue',
        '04:29',
        '+56',
      ]) {
        expect(find.text(hidden), findsNothing, reason: hidden);
      }
      expect(find.textContaining('Proximity Rig'), findsNothing);
      expect(find.textContaining('Private Lounge'), findsNothing);
      expect(find.textContaining("RSVP'd"), findsNothing);
      expect(find.textContaining('Marcus'), findsNothing);
    });

    testWidgets('the sections scroll with the page; the header stays', (
      tester,
    ) async {
      await _open(tester, size: const Size(390, 600));

      await tester.drag(find.text('Discover Events'), const Offset(0, -400));
      await tester.pump();

      expect(
        tester.getRect(find.byType(AppHeader)),
        const Rect.fromLTWH(0, 0, 390, 64),
      );
      expect(tester.getTopLeft(find.byType(LiveNearYouCard)).dy, lessThan(302));
    });
  });

  group('the pictures of the fake data', () {
    testWidgets('each card has its own sample picture', (tester) async {
      await _open(tester, size: const Size(390, 1700));

      final live = tester.widget<LiveNearYouCard>(find.byType(LiveNearYouCard));
      expect(
        live.cover,
        const AssetImage('assets/images/event_cover_live.jpg'),
      );
      expect(
        live.hostAvatar,
        const AssetImage('assets/images/event_host_1.jpg'),
      );
      final invitation = tester.widget<InvitationCard>(
        find.byType(InvitationCard),
      );
      expect(
        invitation.inviterAvatar,
        const AssetImage('assets/images/event_invite_avatar.jpg'),
      );
      final popular = tester
          .widgetList<PopularEventCard>(find.byType(PopularEventCard))
          .toList();
      expect(
        popular[0].image,
        const AssetImage('assets/images/event_popular_1.jpg'),
      );
      expect(
        popular[1].image,
        const AssetImage('assets/images/event_popular_2.jpg'),
      );
    });
  });
}
