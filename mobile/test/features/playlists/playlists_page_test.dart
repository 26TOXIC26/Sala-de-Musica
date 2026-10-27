import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/core/clock/clock.dart';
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

// The Library, the Playlists tab, with the playlists that `GET playlists/` gives (mini
// phases 5.4 to 5.6). The numbers of the places come from the Figma frame "Music Room —
// Playlists Library" (`1:2093`), 390 wide; the playlists below are the ones of that frame,
// so every word and every place is the one of Figma.

/// The time of the tests: the big card was edited 2 minutes before.
final _now = DateTime.utc(2026, 10, 26, 12);

/// The playlists of the Figma frame, as the backend would give them: the big card, the two
/// cards of the grid, and the wide card of *Shared With You*.
List<Map<String, Object?>> _figmaPlaylists() => [
  samplePlaylist(
    id: 'late',
    title: 'Late Night Synthesis',
    description: '',
    myRole: 'OWNER',
    members: 5,
    tracksCount: 28,
    tracks: [
      samplePlaylistTrack(id: 'l1', duration: 3000),
      samplePlaylistTrack(id: 'l2', duration: 3120),
    ],
    updatedAt: '2026-10-26T11:58:00Z',
  ),
  samplePlaylist(
    id: 'pour',
    title: 'Morning Pour Over',
    description: 'Acoustic · Solo',
    isPublic: false,
    myRole: 'OWNER',
    members: 1,
    tracksCount: 42,
    tracks: [samplePlaylistTrack(id: 'p1', duration: 7800)],
    updatedAt: '2026-10-25T09:00:00Z',
  ),
  samplePlaylist(
    id: 'deep',
    title: 'Deep Focus & Minimal Synths',
    description: 'Modular Ambient',
    myRole: 'OWNER',
    members: 1,
    tracksCount: 65,
    tracks: [samplePlaylistTrack(id: 'd1', duration: 13680)],
    updatedAt: '2026-10-24T09:00:00Z',
  ),
  samplePlaylist(
    id: 'loft',
    title: 'Brooklyn Loft Crate',
    description: '',
    creatorName: 'Julian K.',
    myRole: 'EDITOR',
    members: 4,
    tracksCount: 54,
    tracks: [samplePlaylistTrack(id: 'b1', duration: 11520)],
    updatedAt: '2026-10-20T09:00:00Z',
  ),
];

Future<FakeAuthBackend> _open(
  WidgetTester tester, {
  List<Map<String, Object?>>? playlists,
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final backend = FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken
    ..playlists = playlists ?? _figmaPlaylists();
  await pumpApp(
    tester,
    location: AppRoutes.playlists,
    adapter: backend.adapter,
    settleTime: const Duration(milliseconds: 100),
    overrides: [clockProvider.overrideWithValue(() => _now)],
  );
  return backend;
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

    testWidgets('the title block is 16 under the header, 20 from the sides; '
        'the line counts the playlists of the library', (tester) async {
      await _open(tester);

      expect(
        tester.getRect(find.byType(LibraryIntro)),
        const Rect.fromLTWH(20, 80, 350, 42),
      );
      expect(find.text('Crate Library'), findsOneWidget);
      // 4 playlists are the user's (3 made, 1 shared); 2 have other people in them.
      expect(find.text('4 curated lists · 2 collaborative'), findsOneWidget);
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

    testWidgets('the big card is the playlist that was edited last, with its '
        'numbers', (tester) async {
      await _open(tester);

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
      // Nobody needs a license to edit it: the padlock is open.
      expect(iconNamed('lock_open_14.svg'), findsOneWidget);
    });

    testWidgets('the icon of RECENTLY EDITED is the light blue of the file, '
        'not the main cyan', (tester) async {
      await _open(tester);

      expect(
        iconColor(tester, 'laptop_check_17.svg'),
        const ColorFilter.mode(AppColors.statusWarning, BlendMode.srcIn),
      );
    });
  });

  group('the sections under the big card', () {
    testWidgets('YOUR PLAYLISTS: the heading is 24 under the big card; the '
        'grid has no link while every playlist is there', (tester) async {
      await _open(tester, size: const Size(390, 1300));

      final heading = tester.getRect(find.text('YOUR PLAYLISTS'));
      expect(heading.left, 20);
      expect(heading.top, 478);
      expect(heading.height, 20);
      // Two playlists are in the grid (the third is the big card): no *View all*.
      expect(find.byType(LibraryViewAll), findsNothing);
    });

    testWidgets('the grid: two cards of 171, 8 apart, 8 under the heading, '
        'each as high as its content, the newest first', (tester) async {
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
      expect(find.text('Acoustic · Solo'), findsOneWidget);
      expect(find.text('Modular Ambient'), findsOneWidget);
      expect(find.text('Private'), findsOneWidget);
      expect(find.text('Public'), findsOneWidget);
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
        '1 crate at the right edge', (tester) async {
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
      final count = tester.getRect(find.text('1 crate'));
      expect(count.right, 370);
      expect(count.height, 16);
      final style = styleOf(tester, '1 crate');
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
      // The creator is not a collaborator of their own playlist: 4 members, 3 helpers.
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
  });

  group('the pictures', () {
    List<Map<String, Object?>> withCovers() {
      final rows = _figmaPlaylists();
      rows[0]['tracks'] = [
        samplePlaylistTrack(
          id: 'l1',
          art: 'https://img.test/l1.jpg',
          duration: 3000,
        ),
        samplePlaylistTrack(id: 'l2', duration: 3120),
        samplePlaylistTrack(id: 'l3', art: 'https://img.test/l3.jpg'),
      ];
      rows[1]['tracks'] = [
        samplePlaylistTrack(id: 'p1', duration: 7800),
        samplePlaylistTrack(id: 'p2', art: 'https://img.test/p2.jpg'),
      ];
      rows[3]['tracks'] = [
        samplePlaylistTrack(
          id: 'b1',
          art: 'https://img.test/b1.jpg',
          duration: 11520,
        ),
      ];
      return rows;
    }

    testWidgets('the big card draws the covers of the first songs in the '
        'collage; a song with no cover is a music note', (tester) async {
      await _open(tester, playlists: withCovers());

      final images = find.descendant(
        of: find.byType(RecentlyEditedCard),
        matching: find.byType(Image),
      );
      expect(images, findsNWidgets(2));
      expect(
        tester.widget<Image>(images.at(0)).image,
        const NetworkImage('https://img.test/l1.jpg'),
      );
      expect(
        tester.widget<Image>(images.at(1)).image,
        const NetworkImage('https://img.test/l3.jpg'),
      );
    });

    testWidgets('a grid card has the first cover that its playlist has', (
      tester,
    ) async {
      await _open(tester, playlists: withCovers(), size: const Size(390, 1300));

      final image = find.descendant(
        of: find.byType(PlaylistGridCard).first,
        matching: find.byType(Image),
      );
      expect(
        tester.widget<Image>(image).image,
        const NetworkImage('https://img.test/p2.jpg'),
      );
      // The second playlist has no cover: the music note.
      expect(
        find.descendant(
          of: find.byType(PlaylistGridCard).last,
          matching: find.byType(Image),
        ),
        findsNothing,
      );
    });

    testWidgets('the wide card has the picture of its playlist', (
      tester,
    ) async {
      await _open(tester, playlists: withCovers(), size: const Size(390, 1300));

      final image = find.descendant(
        of: find.byType(SharedPlaylistCard),
        matching: find.byType(Image),
      );
      expect(
        tester.widget<Image>(image).image,
        const NetworkImage('https://img.test/b1.jpg'),
      );
    });
  });

  group('the tabs', () {
    testWidgets('"Your Playlists" is open at first', (tester) async {
      await _open(tester);

      expect(
        tester.widget<Text>(find.text('Your Playlists')).style!.color,
        AppColors.actionPrimary,
      );
    });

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
    testWidgets(
      'the other buttons and the cards can be tapped and do nothing',
      (tester) async {
        await _open(tester, size: const Size(390, 1300));

        // (*New Playlist* and *Create Playlist* open the sheet: see
        // `new_playlist_sheet_test.dart`.)
        for (final target in [
          find.text('Edit Tracks'),
          find.text('Play Crate'),
          find.text('Morning Pour Over'),
          iconNamed('play_9.svg').first,
          find.text('Brooklyn Loft Crate'),
          iconNamed('dots_13.svg'),
        ]) {
          await tester.tap(target);
          await tester.pump();
        }

        expect(tester.takeException(), isNull);
        expect(find.byType(PlaylistsPage), findsOneWidget);
      },
    );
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
