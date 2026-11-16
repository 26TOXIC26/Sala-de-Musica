import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_layout.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/features/playlists/create_playlist_prompt.dart';
import 'package:app/features/playlists/library_cyan_button.dart';
import 'package:app/features/playlists/library_intro.dart';
import 'package:app/features/playlists/library_tabs.dart';
import 'package:app/features/playlists/library_view_all.dart';
import 'package:app/features/playlists/playlist_collage.dart';
import 'package:app/features/playlists/playlist_grid.dart';
import 'package:app/features/playlists/playlist_grid_card.dart';
import 'package:app/features/playlists/playlists_page.dart';
import 'package:app/features/playlists/recently_edited_card.dart';
import 'package:app/features/playlists/shared_playlist_card.dart';
import 'package:app/features/profile/my_avatar.dart';
import 'package:app/shared/widgets/app_header.dart';
import 'package:app/shared/widgets/app_tappable.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The Library on every size of window (bonus VI.1). A phone keeps the Figma frame (see
// `playlists_page_test.dart`); a wider page puts its content in a column in the middle, at
// most `AppLayout.wideMaxWidth` wide, with more columns of cards. The page is beside the
// side bar of the tabs: 88 wide on a tablet, 248 on a computer.

final _now = DateTime.utc(2026, 10, 26, 12);

/// The big card, 11 more playlists of the user and 4 that friends shared.
List<Map<String, Object?>> _manyPlaylists() => [
  samplePlaylist(
    id: 'late',
    title: 'Late Night Synthesis',
    myRole: 'OWNER',
    members: 5,
    updatedAt: '2026-10-26T11:58:00Z',
  ),
  for (var i = 0; i < 11; i++)
    samplePlaylist(
      id: 'mine-$i',
      title: 'My crate $i',
      myRole: 'OWNER',
      members: 1,
      updatedAt: '2026-10-${(25 - i).toString().padLeft(2, '0')}T09:00:00Z',
    ),
  for (var i = 0; i < 4; i++)
    samplePlaylist(
      id: 'shared-$i',
      title: 'Shared crate $i',
      creatorName: 'Julian K.',
      myRole: 'EDITOR',
      members: 3,
      // Every other card has no green pill: it is lower than its neighbour.
      requiresLicense: i.isOdd,
      updatedAt: '2026-10-0${i + 1}T09:00:00Z',
    ),
];

Future<void> _open(
  WidgetTester tester,
  Size window, {
  List<Map<String, Object?>>? playlists,
}) async {
  final backend = FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken
    ..playlists = playlists ?? _manyPlaylists();
  await pumpApp(
    tester,
    location: AppRoutes.playlists,
    adapter: backend.adapter,
    window: window,
    settleTime: const Duration(milliseconds: 100),
    overrides: [clockProvider.overrideWithValue(() => _now)],
  );
}

/// Where the content column of the page starts, and how wide it is, for a page that
/// starts at [pageLeft] and is [pageWidth] wide.
({double left, double width}) _content(double pageLeft, double pageWidth) {
  final side = AppLayout.sideInset(pageWidth, maxWidth: AppLayout.wideMaxWidth);
  return (left: pageLeft + side, width: pageWidth - 2 * side);
}

Rect _rect(WidgetTester tester, Finder finder) => tester.getRect(finder);

/// The scroll view of the page (the first one: the tabs scroll inside it).
Finder get _pageScroll => find
    .descendant(
      of: find.byType(PlaylistsPage),
      matching: find.byType(Scrollable),
    )
    .first;

/// The width of a card in [columns] columns of a grid [width] wide.
double _cardWidth(double width, int columns) =>
    (width - (columns - 1) * PlaylistGrid.wideSpacing) / columns;

void main() {
  setUpAll(loadAppFonts);

  group('a tablet held upright (768 x 1024): one column in the middle', () {
    // The rail of the tabs is 88 wide: the page is 680 wide.
    final content = _content(AppLayout.railWidth, 768 - AppLayout.railWidth);

    testWidgets(
      'the title block, the first tab and the header line up with the '
      'content',
      (tester) async {
        await _open(tester, const Size(768, 1024));

        expect(tester.takeException(), isNull);
        final intro = _rect(tester, find.byType(LibraryIntro));
        expect(intro.left, content.left);
        expect(intro.width, content.width);
        expect(_rect(tester, find.text('Your Playlists')).left, content.left);
        // The tabs stay as wide as the page (they scroll with the finger and the mouse).
        expect(_rect(tester, find.byType(LibraryTabs)).width, 768 - 88);
        expect(
          _rect(tester, find.byType(MyAvatar)).right,
          content.left + content.width,
        );
      },
    );

    testWidgets('3 columns of cards, two rows before View all', (tester) async {
      await _open(tester, const Size(768, 1024));

      final columns = PlaylistGrid.columnsFor(content.width);
      expect(columns, 3);
      final cards = find.byType(PlaylistGridCard);
      expect(cards, findsNWidgets(2 * columns));
      expect(find.text('View all (11)'), findsOneWidget);
      final first = _rect(tester, cards.at(0));
      final third = _rect(tester, cards.at(2));
      expect(first.left, content.left);
      expect(first.width, closeTo(_cardWidth(content.width, columns), 0.01));
      expect(third.right, closeTo(content.left + content.width, 0.01));
      expect(third.top, first.top);
      // The second row starts under the first one.
      expect(_rect(tester, cards.at(3)).left, content.left);
    });

    testWidgets('the big card stays alone at the top; the card that asks for a '
        'playlist stays at the end, with a short button in the middle', (
      tester,
    ) async {
      await _open(tester, const Size(768, 1024));

      final featured = _rect(tester, find.byType(RecentlyEditedCard));
      expect(featured.left, content.left);
      expect(featured.width, content.width);
      expect(featured.height, 228);

      await tester.scrollUntilVisible(
        find.byType(CreatePlaylistPrompt),
        300,
        scrollable: _pageScroll,
      );
      final prompt = _rect(tester, find.byType(CreatePlaylistPrompt));
      expect(prompt.left, content.left);
      expect(prompt.width, content.width);
      expect(prompt.top, greaterThan(featured.bottom));
      final button = _rect(
        tester,
        find.descendant(
          of: find.byType(CreatePlaylistPrompt),
          matching: find.byType(LibraryCyanButton),
        ),
      );
      expect(button.width, 320);
      expect(button.center.dx, closeTo(prompt.center.dx, 0.01));
    });

    testWidgets('the shared playlists are one under the other, as wide as the '
        'content (two of them would cut their words)', (tester) async {
      await _open(tester, const Size(768, 1024));

      await tester.scrollUntilVisible(
        find.text('Shared crate 3'),
        300,
        scrollable: _pageScroll,
      );
      final cards = find.byType(SharedPlaylistCard);
      expect(cards, findsNWidgets(4));
      final first = _rect(tester, cards.at(0));
      expect(first.left, content.left);
      expect(first.width, content.width);
      expect(_rect(tester, cards.at(1)).top, first.bottom + 16);
    });

    testWidgets('View all shows every playlist, still in 3 columns', (
      tester,
    ) async {
      await _open(tester, const Size(768, 1024));

      await tester.tap(find.byType(LibraryViewAll));
      await tester.pump();

      expect(find.byType(LibraryViewAll), findsNothing);
      expect(find.byType(PlaylistGridCard), findsNWidgets(11));
    });
  });

  group('a big tablet (1024 x 768)', () {
    final content = _content(AppLayout.railWidth, 1024 - AppLayout.railWidth);

    testWidgets('4 columns of cards; the card that asks for a playlist stands '
        'beside the big card, as high as it', (tester) async {
      await _open(tester, const Size(1024, 768));

      expect(tester.takeException(), isNull);
      expect(PlaylistGrid.columnsFor(content.width), 4);
      expect(find.byType(PlaylistGridCard), findsNWidgets(8));
      expect(
        _rect(tester, find.byType(PlaylistGridCard).first).width,
        closeTo(_cardWidth(content.width, 4), 0.01),
      );

      final featured = _rect(tester, find.byType(RecentlyEditedCard));
      final prompt = _rect(tester, find.byType(CreatePlaylistPrompt));
      expect(featured.left, content.left);
      expect(prompt.right, closeTo(content.left + content.width, 0.01));
      expect(prompt.top, featured.top);
      expect(prompt.height, featured.height);
      expect(prompt.left - featured.right, closeTo(16, 0.01));
      // 3 parts for the big card, 2 for the other.
      expect(featured.width, closeTo((content.width - 16) * 3 / 5, 0.01));
      // The big card has a bigger collage there.
      expect(
        tester.getSize(
          find.descendant(
            of: find.byType(RecentlyEditedCard),
            matching: find.byType(PlaylistCollage),
          ),
        ),
        const Size(88, 88),
      );
      // The section of the user's playlists comes right after the row.
      expect(
        _rect(tester, find.text('YOUR PLAYLISTS')).top,
        featured.bottom + 24,
      );
    });

    testWidgets('the shared playlists stand in 2 columns of the same height', (
      tester,
    ) async {
      await _open(tester, const Size(1024, 768));

      await tester.scrollUntilVisible(
        find.text('Shared crate 3'),
        300,
        scrollable: _pageScroll,
      );
      final cards = find.byType(SharedPlaylistCard);
      final first = _rect(tester, cards.at(0));
      final second = _rect(tester, cards.at(1));
      expect(first.left, content.left);
      expect(first.width, closeTo((content.width - 16) / 2, 0.01));
      expect(second.right, closeTo(content.left + content.width, 0.01));
      expect(second.top, first.top);
      // The second one has no green pill, and is as high as the first one all the same.
      expect(second.height, first.height);
      expect(_rect(tester, cards.at(2)).top, first.bottom + 16);
    });
  });

  group('a computer (1440 x 900)', () {
    // The wide side bar of the tabs is 248 wide: the page is 1192 wide.
    final content = _content(
      AppLayout.sideBarWidth,
      1440 - AppLayout.sideBarWidth,
    );

    testWidgets('5 columns of cards, two rows before View all; 3 columns of '
        'shared playlists', (tester) async {
      await _open(tester, const Size(1440, 900));

      expect(tester.takeException(), isNull);
      expect(PlaylistGrid.columnsFor(content.width), 5);
      expect(find.byType(PlaylistGridCard), findsNWidgets(10));
      expect(find.text('View all (11)'), findsOneWidget);
      final card = _rect(tester, find.byType(PlaylistGridCard).first);
      expect(card.left, content.left);
      // A card stays about as wide as on a phone: its cover stays a small square.
      expect(card.width, inInclusiveRange(180, 240));

      await tester.scrollUntilVisible(
        find.text('Shared crate 3'),
        300,
        scrollable: _pageScroll,
      );
      final shared = find.byType(SharedPlaylistCard);
      expect(
        _rect(tester, shared.at(0)).width,
        closeTo((content.width - 2 * 16) / 3, 0.01),
      );
      expect(_rect(tester, shared.at(2)).top, _rect(tester, shared.at(0)).top);
    });

    testWidgets('the other tabs keep the columns', (tester) async {
      await _open(tester, const Size(1440, 900));

      await tester.tap(find.text('Recently Edited'));
      await tester.pump();

      final cards = find.byType(PlaylistGridCard);
      final first = _rect(tester, cards.at(0));
      expect(_rect(tester, cards.at(4)).top, first.top);
      expect(_rect(tester, cards.at(5)).top, greaterThan(first.top));
      expect(tester.takeException(), isNull);
    });

    testWidgets('with no playlist at all, the card that asks for one is alone, '
        'as wide as a form, in the middle', (tester) async {
      await _open(tester, const Size(1440, 900), playlists: []);

      final prompt = _rect(tester, find.byType(CreatePlaylistPrompt));
      expect(prompt.width, AppLayout.formMaxWidth);
      expect(prompt.center.dx, closeTo(content.left + content.width / 2, 0.01));
      expect(find.byType(RecentlyEditedCard), findsNothing);
    });
  });

  group('a big screen (1920 x 1080)', () {
    final content = _content(
      AppLayout.sideBarWidth,
      1920 - AppLayout.sideBarWidth,
    );

    testWidgets('the content stops at the widest width, in the middle; 6 '
        'columns of cards', (tester) async {
      await _open(tester, const Size(1920, 1080));

      expect(tester.takeException(), isNull);
      expect(content.width, AppLayout.wideMaxWidth);
      final intro = _rect(tester, find.byType(LibraryIntro));
      expect(intro.left, content.left);
      expect(intro.width, AppLayout.wideMaxWidth);
      expect(
        _rect(tester, find.byType(MyAvatar)).right,
        content.left + content.width,
      );
      expect(_rect(tester, find.text('Your Playlists')).left, content.left);
      expect(PlaylistGrid.columnsFor(content.width), 6);
      expect(find.byType(PlaylistGridCard), findsNWidgets(11));
      expect(find.byType(LibraryViewAll), findsNothing);
    });
  });

  group('a phone held sideways (844 x 390)', () {
    final content = _content(AppLayout.railWidth, 844 - AppLayout.railWidth);

    testWidgets('one column in the middle, 3 columns of cards; the page '
        'scrolls to its end without any overflow', (tester) async {
      await _open(tester, const Size(844, 390));

      expect(tester.takeException(), isNull);
      expect(_rect(tester, find.byType(LibraryIntro)).left, content.left);
      expect(PlaylistGrid.columnsFor(content.width), 3);
      // The big card is alone (the content is narrower than 840).
      expect(
        _rect(tester, find.byType(RecentlyEditedCard)).width,
        content.width,
      );

      await tester.drag(find.text('Crate Library'), const Offset(0, -5000));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(CreatePlaylistPrompt), findsOneWidget);
      expect(
        _rect(tester, find.byType(AppHeader)),
        const Rect.fromLTWH(88, 0, 844 - 88.0, 64),
      );
    });
  });

  group('a small phone (320 x 568) keeps the Figma frame', () {
    testWidgets('20 at the sides, two columns of 136, the card alone', (
      tester,
    ) async {
      await _open(tester, const Size(320, 568));

      expect(tester.takeException(), isNull);
      expect(
        _rect(tester, find.byType(LibraryTabs)),
        const Rect.fromLTWH(0, 138, 320, 36),
      );
      expect(
        _rect(tester, find.byType(RecentlyEditedCard)),
        const Rect.fromLTWH(20, 226, 280, 228),
      );
      expect(_rect(tester, find.byType(PlaylistGridCard).first).width, 136);
      // Two rows of two before View all, as before.
      expect(find.byType(PlaylistGridCard), findsNWidgets(4));
    });

    testWidgets('a mouse can drag the tabs to the last one', (tester) async {
      await _open(tester, const Size(320, 568));
      // The last tab is out of sight, after the edge of the phone.
      expect(
        _rect(tester, find.text('Public Crates', skipOffstage: false)).left,
        greaterThan(320),
      );

      await tester.drag(
        find.byType(LibraryTabs),
        const Offset(-300, 0),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();

      expect(_rect(tester, find.text('Public Crates')).right, 300);
    });

    testWidgets('the tabs and View all show a hand to the mouse', (
      tester,
    ) async {
      await _open(tester, const Size(320, 568));

      expect(
        find.descendant(
          of: find.byType(LibraryTabs),
          // (The last tab is out of sight at 320.)
          matching: find.byType(AppTappable, skipOffstage: false),
          skipOffstage: false,
        ),
        findsNWidgets(4),
      );
      expect(
        find.descendant(
          of: find.byType(LibraryViewAll),
          matching: find.byType(AppTappable),
        ),
        findsOneWidget,
      );
    });
  });

  group('cards side by side line up', () {
    /// The big card, then 5 playlists of the user: the second one has a long title (two
    /// lines in its card).
    List<Map<String, Object?>> withLongTitle() => [
      samplePlaylist(
        id: 'late',
        title: 'Late Night Synthesis',
        myRole: 'OWNER',
        updatedAt: '2026-10-26T11:58:00Z',
      ),
      for (var i = 0; i < 5; i++)
        samplePlaylist(
          id: 'mine-$i',
          title: i == 1
              ? 'Deep Focus And Minimal Synths For Long Nights'
              : 'My crate $i',
          myRole: 'OWNER',
          updatedAt: '2026-10-${(25 - i).toString().padLeft(2, '0')}T09:00:00Z',
        ),
    ];

    testWidgets('1440 x 900: a row of the grid has one height, whatever the '
        'title', (tester) async {
      await _open(tester, const Size(1440, 900), playlists: withLongTitle());

      final cards = find.byType(PlaylistGridCard);
      expect(cards, findsNWidgets(5));
      final heights = [
        for (var i = 0; i < 5; i++) _rect(tester, cards.at(i)).height,
      ];
      expect(heights.toSet(), hasLength(1), reason: '$heights');
      expect(
        _rect(tester, cards.at(0)).bottom,
        _rect(tester, cards.at(1)).bottom,
      );
    });

    testWidgets('390 x 844: on a phone each card is as high as its content '
        '(Figma)', (tester) async {
      await _open(tester, const Size(390, 844), playlists: withLongTitle());

      final cards = find.byType(PlaylistGridCard);
      expect(
        _rect(tester, cards.at(1)).height,
        greaterThan(_rect(tester, cards.at(0)).height),
      );
    });

    testWidgets('1440 x 900: the shared cards, with the green pill or not, '
        'start their title at the same height', (tester) async {
      await _open(tester, const Size(1440, 900));

      await tester.scrollUntilVisible(
        find.text('Shared crate 3'),
        300,
        scrollable: _pageScroll,
      );
      // The first two of a row: one has the green pill, the other has not.
      final cards = find.byType(SharedPlaylistCard);
      expect(
        find.descendant(
          of: cards.at(0),
          matching: find.text('Everyone can edit'),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: cards.at(1),
          matching: find.text('Everyone can edit'),
        ),
        findsOneWidget,
      );
      Rect title(int card) => _rect(
        tester,
        find.descendant(of: cards.at(card), matching: find.byType(Text)).first,
      );
      expect(title(0).top, title(1).top);
      expect(
        _rect(tester, cards.at(0)).height,
        _rect(tester, cards.at(1)).height,
      );
    });
  });

  group('a bigger text (the setting of the device)', () {
    void bigText(WidgetTester tester, double scale) {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    }

    // (The header of the tabs is 64 high and has the name of the app above the name of the
    // page on a window under 1200: at x2 it is the header, not the Library, that is too
    // low, so the 2 is tried on the wide side bar only.)
    for (final (scale, window) in const [
      (1.25, Size(1024, 768)),
      (1.5, Size(1024, 768)),
      (1.25, Size(1440, 900)),
      (1.5, Size(1440, 900)),
      (2.0, Size(1440, 900)),
      (2.0, Size(1920, 1080)),
    ]) {
      testWidgets('${window.width.round()} x ${window.height.round()} at '
          'x$scale: the card beside the big card does not overflow', (
        tester,
      ) async {
        bigText(tester, scale);
        await _open(tester, window);

        expect(tester.takeException(), isNull);
        final featured = _rect(tester, find.byType(RecentlyEditedCard));
        final prompt = _rect(tester, find.byType(CreatePlaylistPrompt));
        expect(prompt.top, featured.top);
        expect(prompt.left, greaterThan(featured.right));
      });
    }
  });

  group('a window that is resized', () {
    testWidgets('across the sizes of the layout nothing breaks', (
      tester,
    ) async {
      await _open(tester, const Size(1440, 900));
      expect(find.byType(PlaylistGridCard), findsNWidgets(10));

      for (final (window, cards) in const [
        (Size(768, 1024), 6),
        (Size(390, 844), 4),
        (Size(844, 390), 6),
        (Size(1920, 1080), 11),
        (Size(320, 568), 4),
      ]) {
        tester.view.physicalSize = window;
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: '$window');
        expect(
          find.byType(PlaylistGridCard),
          findsNWidgets(cards),
          reason: '$window',
        );
      }
    });
  });
}
