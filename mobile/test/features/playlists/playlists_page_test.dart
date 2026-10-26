import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/features/events/event_cover_placeholder.dart';
import 'package:app/features/playlists/library_intro.dart';
import 'package:app/features/playlists/library_tabs.dart';
import 'package:app/features/playlists/new_playlist_button.dart';
import 'package:app/features/playlists/playlists_page.dart';
import 'package:app/features/playlists/recently_edited_card.dart';
import 'package:app/features/profile/my_avatar.dart';
import 'package:app/shared/widgets/app_bottom_bar.dart';
import 'package:app/shared/widgets/app_header.dart';
import 'package:app/shared/widgets/placeholder_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The top of the Library, the Playlists tab (mini phase 5.4): the header, the title with
// the button, the tabs and the card of the playlist that was edited last. The numbers come
// from the Figma frame "Music Room — Playlists Library" (`1:2093`), 390 wide. The cards
// under (5.5) and the real playlists (5.6) come later.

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
    location: AppRoutes.playlists,
    adapter: backend.adapter,
    settleTime: const Duration(milliseconds: 100),
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('the places', () {
    testWidgets('the tab is the Playlists tab of the bottom bar', (
      tester,
    ) async {
      await _open(tester);

      expect(find.byType(PlaylistsPage), findsOneWidget);
      expect(find.byType(AppBottomBar), findsOneWidget);
      // It is not the empty page of the first steps any more.
      expect(find.byType(PlaceholderPage), findsNothing);
    });

    testWidgets('the header is 64 high: "Playlists", and the photo of the '
        'user on the right', (tester) async {
      await _open(tester);

      expect(
        tester.getRect(find.byType(AppHeader)),
        const Rect.fromLTWH(0, 0, 390, 64),
      );
      expect(
        find.descendant(
          of: find.byType(AppHeader),
          matching: find.text('Playlists'),
        ),
        findsOneWidget,
      );
      expect(find.byType(MyAvatar), findsOneWidget);
      expect(tester.getRect(find.byType(MyAvatar)).right, 370);
    });

    testWidgets('the title block is 16 under the header, 20 from the sides', (
      tester,
    ) async {
      await _open(tester);

      expect(
        tester.getRect(find.byType(LibraryIntro)),
        const Rect.fromLTWH(20, 80, 350, 42),
      );
      expect(find.text('Crate Library'), findsOneWidget);
      expect(find.text('14 curated lists · 4 collaborative'), findsOneWidget);
      expect(find.byType(NewPlaylistButton), findsOneWidget);
    });

    testWidgets('the tabs are 16 under the title block, as wide as the '
        'phone', (tester) async {
      await _open(tester);

      expect(
        tester.getRect(find.byType(LibraryTabs)),
        const Rect.fromLTWH(0, 138, 390, 36),
      );
      expect(tester.getRect(find.text('Your Playlists')).left, 20);
    });

    testWidgets('the heading is 24 under the tabs; the card is 8 under the '
        'heading', (tester) async {
      await _open(tester);

      final heading = tester.getRect(find.text('RECENTLY EDITED'));
      expect(heading.top, 198);
      expect(heading.height, 20);
      expect(tester.getRect(iconNamed('laptop_check_17.svg')).left, 20);
      expectSize(tester, iconNamed('laptop_check_17.svg'), 16.5, 13.5);
      expect(
        tester.getRect(find.byType(RecentlyEditedCard)),
        const Rect.fromLTWH(20, 226, 350, 228),
      );
    });

    testWidgets('the card shows the sample of Figma', (tester) async {
      await _open(tester);

      // The playlist is open: the padlock is at the end of the title.
      expect(iconNamed('lock_open_14.svg'), findsOneWidget);

      for (final text in [
        'Late Night Synthesis',
        'Collaborative crate · 5 members',
        '28 tracks',
        '1 hr 42 min',
        'Edited 2m ago',
        'Edit Tracks',
        'Play Crate',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
    });
  });

  group('the pictures', () {
    testWidgets('the 4 pictures of the collage are loaded: no music note in '
        'the card', (tester) async {
      await _open(tester);
      // Real files of the app: the decoder needs a moment of real time.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 500)),
      );
      await tester.pump();
      await tester.pump();

      final card = find.byType(RecentlyEditedCard);
      expect(
        find.descendant(of: card, matching: find.byType(Image)),
        findsNWidgets(4),
      );
      expect(
        find.descendant(of: card, matching: find.byType(EventCoverPlaceholder)),
        findsNothing,
      );
    });
  });

  group('the tabs', () {
    testWidgets('the four tabs, in this order', (tester) async {
      await _open(tester);

      final lefts = [
        for (final label in [
          'Your Playlists',
          'Shared With You',
          'Recently Edited',
          'Public Crates',
        ])
          tester.getRect(find.text(label)).left,
      ];
      expect(lefts, orderedEquals([...lefts]..sort()));
      expect(lefts.toSet().length, 4);
    });

    testWidgets('"Your Playlists" is open at first', (tester) async {
      await _open(tester);

      expect(
        tester.widget<Text>(find.text('Your Playlists')).style!.color,
        AppColors.actionPrimary,
      );
    });

    testWidgets('a tap opens another tab (the cyan one changes)', (
      tester,
    ) async {
      await _open(tester);

      await tester.tap(find.text('Shared With You'));
      await tester.pump();

      expect(
        tester.widget<Text>(find.text('Shared With You')).style!.color,
        AppColors.actionPrimary,
      );
      expect(
        tester.widget<Text>(find.text('Your Playlists')).style!.color,
        AppColors.textSoft,
      );
    });

    testWidgets('the last tab can be reached by scrolling the row', (
      tester,
    ) async {
      await _open(tester);

      await tester.drag(find.byType(LibraryTabs), const Offset(-300, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Public Crates'));
      await tester.pump();

      expect(
        tester.widget<Text>(find.text('Public Crates')).style!.color,
        AppColors.actionPrimary,
      );
    });
  });

  group('what does nothing yet', () {
    testWidgets('New Playlist and the two buttons of the card can be tapped', (
      tester,
    ) async {
      await _open(tester);

      for (final label in ['New Playlist', 'Edit Tracks', 'Play Crate']) {
        await tester.tap(find.text(label));
        await tester.pump();
      }

      expect(tester.takeException(), isNull);
      expect(find.byType(PlaylistsPage), findsOneWidget);
    });
  });

  group('small windows', () {
    testWidgets('a short window scrolls the page, without any overflow', (
      tester,
    ) async {
      await _open(tester, size: const Size(390, 300));

      await tester.drag(find.text('Crate Library'), const Offset(0, -100));
      await tester.pump();

      expect(tester.takeException(), isNull);
      // The header stays; the title block went up.
      expect(
        tester.getRect(find.byType(AppHeader)),
        const Rect.fromLTWH(0, 0, 390, 64),
      );
      expect(tester.getTopLeft(find.text('Crate Library')).dy, lessThan(80));
    });

    testWidgets('at the end of the page there are 24 pixels between the card '
        'and the bottom bar', (tester) async {
      await _open(tester, size: const Size(390, 300));
      final bar = tester.getRect(find.byType(AppBottomBar));

      await tester.drag(find.text('Crate Library'), const Offset(0, -3000));
      await tester.pumpAndSettle();

      expect(
        bar.top - tester.getRect(find.byType(RecentlyEditedCard)).bottom,
        closeTo(24, 0.5),
      );
    });

    testWidgets('a narrow phone (320) does not overflow', (tester) async {
      await _open(tester, size: const Size(320, 568));

      expect(tester.takeException(), isNull);
      expect(tester.getRect(find.byType(RecentlyEditedCard)).width, 280);
    });
  });
}
