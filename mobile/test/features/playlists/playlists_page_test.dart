import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/features/events/event_cover_placeholder.dart';
import 'package:app/features/playlists/create_playlist_prompt.dart';
import 'package:app/features/playlists/library_intro.dart';
import 'package:app/features/playlists/library_tabs.dart';
import 'package:app/features/playlists/library_view_all.dart';
import 'package:app/features/playlists/new_playlist_button.dart';
import 'package:app/features/playlists/playlist_grid_card.dart';
import 'package:app/features/playlists/playlists_page.dart';
import 'package:app/features/playlists/recently_edited_card.dart';
import 'package:app/features/playlists/shared_playlist_card.dart';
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

  group('the sections under the first card (mini phase 5.5)', () {
    testWidgets('YOUR PLAYLISTS: the heading is 24 under the first card; View '
        'all (10) is at the right edge', (tester) async {
      await _open(tester, size: const Size(390, 1300));

      final heading = tester.getRect(find.text('YOUR PLAYLISTS'));
      expect(heading.left, 20);
      expect(heading.top, 478);
      expect(heading.height, 20);
      final link = tester.getRect(find.byType(LibraryViewAll));
      expect(link.right, 370);
      expect(link.center.dy, closeTo(488, 0.001));
      expect(find.text('View all (10)'), findsOneWidget);
    });

    testWidgets('the grid: two cards of 171, 8 apart, 8 under the heading, '
        'each as high as its content', (tester) async {
      await _open(tester, size: const Size(390, 1300));

      final cards = find.byType(PlaylistGridCard);
      expect(cards, findsNWidgets(2));
      expect(
        tester.getRect(cards.at(0)),
        const Rect.fromLTWH(20, 506, 171, 239),
      );
      expect(
        tester.getRect(cards.at(1)),
        const Rect.fromLTWH(199, 506, 171, 259),
      );
      expect(find.text('Morning Pour Over'), findsOneWidget);
      expect(find.text('Deep Focus & Minimal Synths'), findsOneWidget);
      expect(find.text('Private'), findsOneWidget);
      expect(find.text('Public'), findsOneWidget);
      expect(find.text('Acoustic · Solo'), findsOneWidget);
      expect(find.text('Modular Ambient'), findsOneWidget);
      expect(find.text('42 tracks · 2h 10m'), findsOneWidget);
      expect(find.text('65 tracks · 3h 48m'), findsOneWidget);
    });

    testWidgets('no pill with the likes: the backend has no likes', (
      tester,
    ) async {
      await _open(tester, size: const Size(390, 1300));

      expect(find.text('128'), findsNothing);
      expect(iconNamed('heart_17.svg'), findsNothing);
    });

    testWidgets('SHARED WITH YOU: 24 under the grid, with a green icon of 15; '
        '3 crates at the right edge', (tester) async {
      await _open(tester, size: const Size(390, 1300));

      final heading = tester.getRect(find.text('SHARED WITH YOU'));
      expect(heading.top, 789);
      expect(heading.height, 20);
      final icon = tester.getRect(iconNamed('users_15.svg'));
      expect(icon.left, 20);
      expectSize(tester, iconNamed('users_15.svg'), 15, 15);
      expect(heading.left - icon.right, closeTo(4, 0.001));
      expect(
        iconColor(tester, 'users_15.svg'),
        const ColorFilter.mode(AppColors.statusSuccess, BlendMode.srcIn),
      );
      final count = tester.getRect(find.text('3 crates'));
      expect(count.right, 370);
      expect(count.height, 16);
      final style = styleOf(tester, '3 crates');
      expect(style.color, AppColors.textSoft);
      expect(style.fontSize, 12);
      expect(style.fontWeight, FontWeight.w500);
      expect(style.height, closeTo(16 / 12, 0.0001));
      expect(style.letterSpacing, 0.24);
    });

    testWidgets('the wide card is 350 x 135, 8 under its heading', (
      tester,
    ) async {
      await _open(tester, size: const Size(390, 1300));

      expect(
        tester.getRect(find.byType(SharedPlaylistCard)),
        const Rect.fromLTWH(20, 817, 350, 135),
      );
      expect(find.text('Brooklyn Loft Crate'), findsOneWidget);
      expect(find.text('Everyone can edit'), findsOneWidget);
      expect(find.text('54 tracks · 3h 12m'), findsOneWidget);
      expect(
        find.textContaining(
          'Curated by Julian K. · 3 collaborators',
          findRichText: true,
        ),
        findsOneWidget,
      );
    });

    testWidgets('nothing about offline: the backend cannot download', (
      tester,
    ) async {
      await _open(tester, size: const Size(390, 1300));

      expect(find.textContaining('offline'), findsNothing);
    });

    testWidgets('the card that asks for a playlist is 24 under, 350 x 236', (
      tester,
    ) async {
      await _open(tester, size: const Size(390, 1300));

      expect(
        tester.getRect(find.byType(CreatePlaylistPrompt)),
        const Rect.fromLTWH(20, 976, 350, 236),
      );
      expect(find.text('Start a collaborative crate'), findsOneWidget);
      expect(find.text('Create Playlist'), findsOneWidget);
    });

    testWidgets('the icon of RECENTLY EDITED is the light blue of the file, '
        'not the main cyan', (tester) async {
      await _open(tester);

      expect(
        iconColor(tester, 'laptop_check_17.svg'),
        const ColorFilter.mode(AppColors.statusWarning, BlendMode.srcIn),
      );
    });

    testWidgets('the new buttons and cards can be tapped and do nothing yet', (
      tester,
    ) async {
      await _open(tester, size: const Size(390, 1300));

      for (final target in [
        find.text('View all (10)'),
        find.text('Morning Pour Over'),
        iconNamed('play_9.svg').first,
        find.text('Brooklyn Loft Crate'),
        iconNamed('dots_13.svg'),
        find.text('Create Playlist'),
      ]) {
        await tester.tap(target);
        await tester.pump();
      }

      expect(tester.takeException(), isNull);
      expect(find.byType(PlaylistsPage), findsOneWidget);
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

    testWidgets('the 2 covers of the grid and the picture of the wide card '
        'are loaded: no music note on the page', (tester) async {
      await _open(tester, size: const Size(390, 1300));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 500)),
      );
      await tester.pump();
      await tester.pump();

      expect(
        find.descendant(
          of: find.byType(PlaylistGridCard),
          matching: find.byType(Image),
        ),
        findsNWidgets(2),
      );
      expect(
        find.descendant(
          of: find.byType(SharedPlaylistCard),
          matching: find.byType(Image),
        ),
        findsOneWidget,
      );
      expect(find.byType(EventCoverPlaceholder), findsNothing);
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

    testWidgets('at the end of the page there are 24 pixels between the last '
        'card and the bottom bar', (tester) async {
      await _open(tester, size: const Size(390, 300));
      final bar = tester.getRect(find.byType(AppBottomBar));

      await tester.drag(find.text('Crate Library'), const Offset(0, -5000));
      await tester.pumpAndSettle();

      expect(
        bar.top - tester.getRect(find.byType(CreatePlaylistPrompt)).bottom,
        closeTo(24, 0.5),
      );
    });

    testWidgets('a narrow phone (320) does not overflow', (tester) async {
      await _open(tester, size: const Size(320, 568));

      expect(tester.takeException(), isNull);
      expect(tester.getRect(find.byType(RecentlyEditedCard)).width, 280);
      // The two cards of the grid share the 280 (136 each).
      expect(tester.getRect(find.byType(PlaylistGridCard).first).width, 136);
    });
  });
}
