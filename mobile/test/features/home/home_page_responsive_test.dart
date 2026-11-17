import 'package:app/app/router/app_routes.dart';
import 'package:app/app/router/main_shell.dart';
import 'package:app/app/theme/app_layout.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/features/events/events_page.dart';
import 'package:app/features/home/beacon_card.dart';
import 'package:app/features/home/community_queue_card.dart';
import 'package:app/features/home/home_empty_card.dart';
import 'package:app/features/home/home_event_card.dart';
import 'package:app/features/home/home_greeting.dart';
import 'package:app/features/home/home_page.dart';
import 'package:app/features/home/home_section_heading.dart';
import 'package:app/features/home/home_view.dart';
import 'package:app/features/home/quick_actions.dart';
import 'package:app/features/home/taste_row.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/app_header.dart';
import 'package:app/shared/widgets/header_actions.dart';
import 'package:app/shared/widgets/pressable_surface.dart';
import 'package:app/shared/widgets/responsive_layout.dart';
import 'package:app/shared/widgets/small_pill_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The Home page on any screen (bonus VI.1). A phone keeps the Figma frame (see
// home_page_test.dart); a wider page puts the same parts in a column at most 1240 wide in
// the middle, two cards side by side when two cards of Figma (350) fit, and the playlists on
// a shelf as wide as the column.

final _evening = DateTime(2026, 10, 27, 20);

/// The seed room (live, with the queue of the seed), a room that starts in 20 minutes, and
/// [playlists] public playlists.
FakeAuthBackend _backend({
  bool live = true,
  bool songInPlay = true,
  int playlists = 6,
}) {
  String at(Duration from) => _evening.add(from).toUtc().toIso8601String();
  final backend = FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken
    ..events = [
      if (live) sampleEvent(),
      sampleEvent(
        id: 'e-soon',
        title: 'Sunset Vinyl Session',
        windowStart: at(const Duration(minutes: 20)),
        windowEnd: at(const Duration(hours: 3)),
        tracks: 0,
      ),
    ]
    ..playlists = [
      for (var i = 0; i < playlists; i++)
        samplePlaylist(
          id: 'p-$i',
          title: 'Playlist $i',
          updatedAt: '2026-10-${10 + i}T10:00:00Z',
        ),
    ];
  if (!songInPlay) backend.queues = {};
  return backend;
}

Future<GoRouter> _open(
  WidgetTester tester,
  Size window, {
  FakeAuthBackend? backend,
}) {
  return pumpApp(
    tester,
    window: window,
    adapter: (backend ?? _backend()).adapter,
    settleTime: const Duration(milliseconds: 100),
    overrides: [clockProvider.overrideWithValue(() => _evening)],
  );
}

/// The width of the bar of the tabs on the left of a [window] (none on a phone).
double _bar(Size window) {
  if (WindowSize.forWidth(window.width).isCompact) return 0;
  return MainShell.showsSideBar(window)
      ? AppLayout.sideBarWidth
      : AppLayout.railWidth;
}

/// Where the column of the page is in a [window]: its left edge and its width.
({double left, double width}) _column(Size window) {
  final bar = _bar(window);
  final page = window.width - bar;
  final side = AppLayout.sideInset(page, maxWidth: AppLayout.wideMaxWidth);
  return (left: bar + side, width: page - 2 * side);
}

Finder _heading(String title) => find.ancestor(
  of: find.text(title),
  matching: find.byType(HomeSectionHeading),
);

Finder get _scroll => find.descendant(
  of: find.byType(HomePage),
  matching: find.byType(SingleChildScrollView),
);

Rect _rect(WidgetTester tester, Type type) => tester.getRect(find.byType(type));

Future<ResponseBody> _serverIsOff(RequestOptions options) async {
  throw DioException.connectionError(
    requestOptions: options,
    reason: 'The server is off (a fake, for the test).',
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('the column', () {
    testWidgets('a computer (1440 x 900): beside the side bar the column is '
        '1112 wide with 40 on each side, and the header lines up with it', (
      tester,
    ) async {
      const window = Size(1440, 900);
      await _open(tester, window);

      final column = _column(window);
      expect(column, (
        left:
            AppLayout.sideBarWidth + AppLayout.pagePadding(WindowSize.expanded),
        width: 1440 - AppLayout.sideBarWidth - 2 * 40.0,
      ));
      final greeting = _rect(tester, HomeGreeting);
      expect(greeting.left, column.left);
      expect(greeting.width, column.width);
      expect(
        tester
            .getRect(
              find.descendant(
                of: find.byType(AppHeader),
                matching: find.text('Home'),
              ),
            )
            .left,
        column.left,
      );
      expect(_rect(tester, HeaderActions).right, column.left + column.width);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a big screen (1920 x 1080): the column is at most 1240 wide, '
        'in the middle of the page', (tester) async {
      const window = Size(1920, 1080);
      await _open(tester, window);

      final greeting = _rect(tester, HomeGreeting);
      expect(greeting.width, AppLayout.wideMaxWidth);
      expect(
        greeting.center.dx,
        AppLayout.sideBarWidth + (window.width - AppLayout.sideBarWidth) / 2,
      );
      expect(_rect(tester, HeaderActions).right, greeting.right);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the scroll view keeps the whole page (the wheel works over '
        'the margins), 16 above the column and 24 under it', (tester) async {
      const window = Size(1920, 1080);
      await _open(tester, window);

      expect(_scroll, findsOneWidget);
      expect(tester.getRect(_scroll).left, AppLayout.sideBarWidth);
      expect(tester.getRect(_scroll).right, window.width);
      final bottom = MediaQuery.paddingOf(tester.element(find.byType(HomePage)))
          .bottom;
      expect(
        tester.widget<SingleChildScrollView>(_scroll).padding,
        EdgeInsets.only(top: 16, bottom: 24 + bottom),
      );
    });

    testWidgets('a narrow window with the rail (640 x 900): the page is only '
        '552 wide, so it keeps the phone layout', (tester) async {
      const window = Size(640, 900);
      await _open(tester, window);

      final page = window.width - AppLayout.railWidth;
      expect(WindowSize.forWidth(page), WindowSize.compact);
      expect(
        _rect(tester, HomeGreeting),
        Rect.fromLTWH(AppLayout.railWidth + 20, 80, page - 40, 48),
      );
      expect(_rect(tester, TasteRow).left, AppLayout.railWidth);
      expect(_rect(tester, TasteRow).width, page);
      expect(tester.takeException(), isNull);
    });
  });

  group('the top: two columns when two cards of 350 fit side by side', () {
    for (final window in const [
      Size(1024, 768),
      Size(1440, 900),
      Size(1920, 1080),
    ]) {
      testWidgets('${window.width.toInt()} x ${window.height.toInt()}: the '
          'card of the live room and the buttons on the left of the queue; '
          'the two sides end at the same line', (tester) async {
        await _open(tester, window);

        final column = _column(window);
        final half = (column.width - AppLayout.columnGap) / 2;
        expect(half, greaterThanOrEqualTo(HomePage.minCardWidth));
        final beacon = _rect(tester, BeaconCard);
        final actions = _rect(tester, QuickActions);
        final queue = _rect(tester, CommunityQueueCard);
        final heading = tester.getRect(_heading('Community Queue In Play'));
        expect(beacon.left, column.left);
        expect(beacon.width, half);
        expect(beacon.top, _rect(tester, HomeGreeting).bottom + 12);
        expect(actions.left, column.left);
        expect(actions.width, half);
        expect(actions.top, beacon.bottom + 12);
        expect(heading.top, beacon.top);
        expect(heading.left, column.left + half + AppLayout.columnGap);
        expect(queue.left, heading.left);
        expect(queue.width, half);
        expect(queue.top, heading.bottom + 4);
        expect(queue.bottom, actions.bottom);
        // The buttons keep the height of a tile on a phone (1 + 14 + 40 + 8 + 16 + 14 + 1);
        // the queue card takes the free room.
        expect(actions.height, 94);
        expect(queue.height, greaterThan(136));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('no song in play: the card of the live room and the three '
        'buttons side by side, as high as each other', (tester) async {
      const window = Size(1440, 900);
      await _open(tester, window, backend: _backend(songInPlay: false));

      expect(find.byType(CommunityQueueCard), findsNothing);
      final column = _column(window);
      final half = (column.width - AppLayout.columnGap) / 2;
      final beacon = _rect(tester, BeaconCard);
      final actions = _rect(tester, QuickActions);
      expect(beacon.left, column.left);
      expect(beacon.width, half);
      expect(actions.left, beacon.right + AppLayout.columnGap);
      expect(actions.width, half);
      expect(actions.top, beacon.top);
      expect(actions.height, beacon.height);
      // Each tile takes the whole height, with its round and its word in the middle.
      final tile = find
          .ancestor(
            of: find.text('Join Event'),
            matching: find.byType(PressableSurface),
          )
          .first;
      final tileRect = tester.getRect(tile);
      final round = tester.getRect(
        find.descendant(of: tile, matching: find.byType(SizedBox)).first,
      );
      expect(tileRect.height, beacon.height);
      expect(round.size, const Size.square(40));
      expect(
        round.top - tileRect.top,
        tileRect.bottom - tester.getRect(find.text('Join Event')).bottom,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'no live room, a computer (1440 x 900): the three buttons alone '
      'have the whole column and lie down, 78 high',
      (tester) async {
        const window = Size(1440, 900);
        await _open(tester, window, backend: _backend(live: false));

        expect(find.byType(BeaconCard), findsNothing);
        expect(find.byType(CommunityQueueCard), findsNothing);
        final column = _column(window);
        // The column is 1112, more than QuickActions.wideMinWidth (856).
        expect(column.width, greaterThanOrEqualTo(QuickActions.wideMinWidth));
        expect(
          _rect(tester, QuickActions),
          Rect.fromLTWH(
            column.left,
            _rect(tester, HomeGreeting).bottom + 12,
            column.width,
            // 1 (line) + 16 + 44 (icon) + 16 + 1 (line).
            78,
          ),
        );
        // A tile that lies down says what its button does under its word.
        expect(find.text('Find a live room'), findsOneWidget);
        expect(find.text('Start a voting session'), findsOneWidget);
        expect(find.text('Build one with friends'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'no live room, 1000 x 768 (a column of 832, under 856): the '
      'three buttons alone keep the tiles of a phone, over the whole column',
      (tester) async {
        const window = Size(1000, 768);
        await _open(tester, window, backend: _backend(live: false));

        expect(find.byType(BeaconCard), findsNothing);
        final column = _column(window);
        expect(column.width, lessThan(QuickActions.wideMinWidth));
        // Two cards of 350 fit, so the page is in two columns, but the buttons are alone.
        expect(
          _rect(tester, QuickActions),
          Rect.fromLTWH(
            column.left,
            _rect(tester, HomeGreeting).bottom + 12,
            column.width,
            // The tile of a phone: 1 + 14 + 40 + 8 + 16 + 14 + 1.
            94,
          ),
        );
        expect(find.text('Find a live room'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('a wide phone held sideways (915 x 412): two columns too, and '
        'the header goes up with the page', (tester) async {
      const window = Size(915, 412);
      await _open(tester, window);

      final column = _column(window);
      final half = (column.width - AppLayout.columnGap) / 2;
      expect(half, greaterThanOrEqualTo(HomePage.minCardWidth));
      final beacon = _rect(tester, BeaconCard);
      expect(beacon.left, column.left);
      expect(beacon.width, half);
      expect(_rect(tester, QuickActions).top, beacon.bottom + 12);
      expect(
        _rect(tester, CommunityQueueCard).left,
        beacon.right + AppLayout.columnGap,
      );
      // Join and the three buttons are on the first screen.
      expect(_rect(tester, QuickActions).bottom, lessThan(window.height));
      expect(_rect(tester, AppHeader).top, 0);

      await tester.drag(_scroll, const Offset(0, -200));
      await tester.pumpAndSettle();

      expect(_rect(tester, AppHeader).top, lessThan(0));
      expect(tester.takeException(), isNull);
    });
  });

  group('the curated rooms', () {
    testWidgets('a computer: two columns; the two cards as high as each other, '
        'their hosts and Tune In on one line', (tester) async {
      const window = Size(1440, 900);
      await _open(tester, window);

      final column = _column(window);
      final half = (column.width - AppLayout.columnGap) / 2;
      final cards = find.byType(HomeEventCard);
      expect(cards, findsNWidgets(HomeView.curatedLimit));
      final first = tester.getRect(cards.first);
      final second = tester.getRect(cards.last);
      expect(first.left, column.left);
      expect(first.width, half);
      expect(second.left, first.right + AppLayout.columnGap);
      expect(second.width, half);
      expect(second.top, first.top);
      // The first one has the song that plays (169 high); the second, without it, is
      // as high.
      expect(first.height, 169);
      expect(second.height, first.height);
      expect(
        tester.getRect(find.text('Tune In').last).top,
        tester.getRect(find.text('Tune In').first).top,
      );
      expect(
        tester.getRect(_heading('Curated Active Events')).width,
        column.width,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('no room and no playlist: the two cards are as wide as the '
        'column, with the button at the right end', (tester) async {
      const window = Size(1440, 900);
      await _open(tester, window, backend: _backend(playlists: 0)..events = []);

      final column = _column(window);
      expect(find.byType(HomeEmptyCard), findsNWidgets(2));
      expect(find.text('No live rooms right now.'), findsOneWidget);
      expect(find.text('No public playlists yet.'), findsOneWidget);
      for (final card in tester.widgetList(find.byType(HomeEmptyCard))) {
        final rect = tester.getRect(find.byWidget(card));
        expect(rect.left, column.left);
        expect(rect.width, column.width);
        // The column is over 560 wide, so the button is at the right end, in the middle
        // of the height: 16 + 44 (the round icon) + 16.
        expect(rect.height, 76);
        final button = tester.getRect(
          find.descendant(
            of: find.byWidget(card),
            matching: find.byType(SmallPillButton),
          ),
        );
        expect(button.right, rect.right - 16);
        expect(button.center.dy, rect.center.dy);
      }
      expect(find.text('Create a room'), findsOneWidget);
      expect(find.text('New playlist'), findsOneWidget);
    });

    testWidgets('no room and no playlist on a phone (390 x 844): the two cards '
        'are as wide as the column, with the button under the words', (
      tester,
    ) async {
      await _open(
        tester,
        const Size(390, 844),
        backend: _backend(playlists: 0)..events = [],
      );

      expect(find.byType(HomeEmptyCard), findsNWidgets(2));
      for (final card in tester.widgetList(find.byType(HomeEmptyCard))) {
        final rect = tester.getRect(find.byWidget(card));
        expect(rect.left, 20);
        expect(rect.width, 350);
        // The words (20 + 2 + 18), 12 and the button (32) in a padding of 16:
        // 16 + 84 + 16.
        expect(rect.height, 116);
        final button = tester.getRect(
          find.descendant(
            of: find.byWidget(card),
            matching: find.byType(SmallPillButton),
          ),
        );
        // Under the words, which start after the icon (44) and 14.
        expect(button.left, rect.left + 16 + 44 + 14);
        expect(button.bottom, rect.bottom - 16);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('rooms that cannot be read: the red banner is as wide as the '
        'column, and Try again works', (tester) async {
      const window = Size(1024, 768);
      final backend = _backend()..eventsAnswer = _serverIsOff;
      await _open(tester, window, backend: backend);

      final column = _column(window);
      final banner = _rect(tester, AppBanner);
      expect(banner.left, column.left);
      expect(banner.width, column.width);

      backend.eventsAnswer = null;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byType(HomeEventCard), findsNWidgets(2));
    });
  });

  group('the shelf of playlists', () {
    for (final (window, cards) in const [
      (Size(768, 1024), 3),
      (Size(1024, 768), 4),
      (Size(1440, 900), 6),
      (Size(1920, 1080), 6),
    ]) {
      testWidgets('${window.width.toInt()} x ${window.height.toInt()}: '
          '$cards cards fill the column, the first one under the headings', (
        tester,
      ) async {
        await _open(tester, window);

        final column = _column(window);
        final width = TasteRow.cardWidthToFill(
          column.width,
          maxCards: tasteLimit,
        );
        expect(
          width,
          moreOrLessEquals((column.width - TasteRow.gap * (cards - 1)) / cards),
        );
        expect(width, greaterThanOrEqualTo(TasteRow.phoneCardWidth));
        final shown = find.byType(TasteCard);
        final first = tester.getRect(shown.first);
        expect(first.left, column.left);
        expect(first.width, moreOrLessEquals(width));
        expect(
          tester.getRect(shown.at(cards - 1)).right,
          moreOrLessEquals(column.left + column.width),
        );
        // The row goes from one edge of the page to the other, as high as its cards:
        // the square picture and the 54 of the words under it.
        final row = _rect(tester, TasteRow);
        expect(row.left, _bar(window));
        expect(row.right, window.width);
        expect(row.height, moreOrLessEquals(width + 54));
        expect(first.height, row.height);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('a mouse drags the shelf when more playlists than fit', (
      tester,
    ) async {
      await _open(tester, const Size(1024, 768));
      await tester.ensureVisible(find.byType(TasteRow));
      await tester.pumpAndSettle();
      final before = tester.getRect(find.byType(TasteCard).first).left;

      await tester.drag(
        find.byType(TasteRow),
        const Offset(-200, 0),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();

      expect(
        tester.getRect(find.byType(TasteCard).first).left,
        lessThan(before),
      );
    });
  });

  group('a tablet held upright (768 x 1024)', () {
    testWidgets('two cards of 350 do not fit in 616: one column as on a phone, '
        '32 from the edges', (tester) async {
      const window = Size(768, 1024);
      await _open(tester, window);

      final column = _column(window);
      expect(
        column.width,
        window.width -
            AppLayout.railWidth -
            2 * AppLayout.pagePadding(WindowSize.medium),
      );
      final beacon = _rect(tester, BeaconCard);
      final actions = _rect(tester, QuickActions);
      final heading = tester.getRect(_heading('Community Queue In Play'));
      final queue = _rect(tester, CommunityQueueCard);
      // The page is 680 wide (600 or more): the greeting is 54 high (16 + 2 + 36), so the
      // card is at 80 + 54 + 12; the buttons are 94 high, 12 under the card.
      expect(beacon, Rect.fromLTWH(column.left, 146, column.width, 91));
      expect(actions, Rect.fromLTWH(column.left, 249, column.width, 94));
      expect(heading.top, actions.bottom + 20);
      expect(queue, Rect.fromLTWH(column.left, 391, column.width, 136));
      final cards = find.byType(HomeEventCard);
      final first = tester.getRect(cards.first);
      final second = tester.getRect(cards.last);
      expect(first.left, column.left);
      expect(first.width, column.width);
      expect(second.left, column.left);
      expect(second.top, first.bottom + 8);
      expect(tester.takeException(), isNull);
    });
  });

  group('a phone held sideways (844 x 390)', () {
    testWidgets('one column beside the rail, and the header goes up with the '
        'page so the cards get the whole height', (tester) async {
      const window = Size(844, 390);
      await _open(tester, window);

      final column = _column(window);
      expect(column.left, AppLayout.railWidth + 32);
      expect(_rect(tester, BeaconCard).width, column.width);
      expect(
        _rect(tester, QuickActions).top,
        _rect(tester, BeaconCard).bottom + 12,
      );
      expect(_rect(tester, AppHeader).top, 0);
      expect(_scroll, findsOneWidget);

      await tester.drag(_scroll, const Offset(0, -200));
      await tester.pumpAndSettle();

      expect(_rect(tester, AppHeader).top, lessThan(0));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a high wide page keeps its header in place', (tester) async {
      await _open(tester, const Size(1024, 768));

      await tester.drag(_scroll, const Offset(0, -200));
      await tester.pumpAndSettle();

      expect(_rect(tester, AppHeader).top, 0);
    });
  });

  group('a small phone (320 x 568)', () {
    testWidgets('the Figma column: 20 on each side, the row edge to edge', (
      tester,
    ) async {
      await _open(tester, const Size(320, 568));

      expect(_rect(tester, AppHeader), const Rect.fromLTWH(0, 0, 320, 64));
      expect(_rect(tester, HomeGreeting), const Rect.fromLTWH(20, 80, 280, 48));
      expect(_rect(tester, BeaconCard), const Rect.fromLTWH(20, 140, 280, 91));
      expect(
        _rect(tester, QuickActions),
        const Rect.fromLTWH(20, 243, 280, 94),
      );
      expect(_rect(tester, CommunityQueueCard).width, 280);
      final cards = find.byType(HomeEventCard);
      expect(tester.getRect(cards.first).width, 280);
      expect(
        tester.getRect(cards.last).top,
        tester.getRect(cards.first).bottom + 8,
      );
      final row = _rect(tester, TasteRow);
      expect((row.left, row.width, row.height), (0, 320, 214));
      expect(
        tester.getRect(find.byType(TasteCard).first),
        Rect.fromLTWH(20, row.top, 160, 214),
      );
      expect(_scroll, findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('a bigger text (the setting of the device)', () {
    void bigText(WidgetTester tester, double scale) {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    }

    for (final scale in const [1.3, 2.0]) {
      testWidgets('x$scale: the taste row grows with the words of its cards, '
          'so they never come out of it', (tester) async {
        bigText(tester, scale);
        await tester.pumpWidget(
          cardPage(
            const TasteRow(
              picks: [
                TastePick(
                  title: 'Warm Neo-Soul',
                  subtitle: 'Cleo Sol, Jordan Rakei',
                  tracksCount: 18,
                ),
              ],
            ),
          ),
        );

        final row = _rect(tester, TasteRow);
        expect(
          row.height,
          moreOrLessEquals(
            TasteCard.heightFor(
              TasteRow.phoneCardWidth,
              TextScaler.linear(scale),
            ),
          ),
        );
        expect(row.height, greaterThan(214));
        expect(_rect(tester, TasteCard).height, row.height);
        // The line under the name ends at least 8 above the bottom of the row, as at the
        // normal size (the text engine may round a line down a little, never up).
        expect(
          tester.getRect(find.text('Cleo Sol, Jordan Rakei')).bottom,
          lessThanOrEqualTo(row.bottom - 8),
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('a phone (390 x 844) at x1.3: the page has no overflow, the '
        'taste row is as high as its cards', (tester) async {
      bigText(tester, 1.3);
      await _open(tester, const Size(390, 844));

      final row = _rect(tester, TasteRow);
      expect(row.width, 390);
      expect(
        row.height,
        moreOrLessEquals(
          TasteCard.heightFor(
            TasteRow.phoneCardWidth,
            const TextScaler.linear(1.3),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('1024 x 768 at x1.3: two bigger cards do not fit, so the page '
        'keeps one column', (tester) async {
      bigText(tester, 1.3);
      const window = Size(1024, 768);
      await _open(tester, window);

      final column = _column(window);
      // Two cards of 350 would fit in 856, but not two cards of 350 x 1.3.
      expect(
        ResponsiveGrid.columnsFor(
          column.width,
          minItemWidth: HomePage.minCardWidth,
          maxColumns: 2,
        ),
        2,
      );
      expect(_rect(tester, BeaconCard).width, column.width);
      expect(_rect(tester, CommunityQueueCard).width, column.width);
      final cards = find.byType(HomeEventCard);
      expect(tester.getRect(cards.first).width, column.width);
      expect(
        tester.getRect(cards.last).top,
        tester.getRect(cards.first).bottom + 8,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('1440 x 900 at x1.3: the column still holds two bigger cards', (
      tester,
    ) async {
      bigText(tester, 1.3);
      const window = Size(1440, 900);
      await _open(tester, window);

      final column = _column(window);
      final half = (column.width - AppLayout.columnGap) / 2;
      expect(half, greaterThanOrEqualTo(HomePage.minCardWidth * 1.3));
      expect(_rect(tester, BeaconCard).width, half);
      final cards = find.byType(HomeEventCard);
      expect(tester.getRect(cards.first).width, half);
      expect(tester.getRect(cards.last).top, tester.getRect(cards.first).top);
      expect(tester.takeException(), isNull);
    });
  });

  group('on a computer the links and the cards answer the mouse and the '
      'keyboard', () {
    Future<void> hover(WidgetTester tester, Finder target) async {
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: tester.getCenter(target));
      await tester.pump();
    }

    MouseCursor cursor() =>
        RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1)!;

    testWidgets('Explore all: the hand, and Enter opens the Events tab', (
      tester,
    ) async {
      final router = await _open(tester, const Size(1440, 900));

      await hover(tester, find.text('Explore all'));
      expect(cursor(), SystemMouseCursors.click);

      Focus.of(tester.element(find.text('Explore all'))).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      expect(find.byType(EventsPage), findsOneWidget);
      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        AppRoutes.events,
      );
    });

    testWidgets('a taste card and its play round: the hand, the Tab key '
        'reaches them, and Enter presses them', (tester) async {
      final taps = <String>[];
      await tester.pumpWidget(
        cardPage(
          TasteRow(
            picks: [
              TastePick(
                title: 'Warm Neo-Soul',
                subtitle: 'Cleo Sol',
                tracksCount: 18,
                onTap: () => taps.add('card'),
                onPlay: () => taps.add('play'),
              ),
            ],
          ),
        ),
      );

      await hover(tester, find.text('Warm Neo-Soul'));
      expect(cursor(), SystemMouseCursors.click);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();

      expect(taps, ['card', 'play']);
    });
  });
}
