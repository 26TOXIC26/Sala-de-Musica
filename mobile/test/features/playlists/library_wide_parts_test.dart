import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/playlists/create_playlist_prompt.dart';
import 'package:app/features/playlists/library_cyan_button.dart';
import 'package:app/features/playlists/library_tabs.dart';
import 'package:app/features/playlists/playlist_collage.dart';
import 'package:app/features/playlists/playlist_grid.dart';
import 'package:app/features/playlists/recently_edited_card.dart';
import 'package:app/features/playlists/shared_playlist_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The parts of the Library that change on a wide page (bonus VI.1): the grid with more
// columns, the tabs that line up with the content, the short button of the card that asks
// for a playlist, the bigger collage of the big card. Their defaults are the Figma phone
// (see the tests of each part).

/// Draws [child] [width] wide at the top left of a window wide enough.
Widget _page(Widget child, {double width = 800}) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: width, child: child),
      ),
    ),
  );
}

Widget _box(String label, double height) =>
    SizedBox(key: Key(label), height: height);

Rect _rect(WidgetTester tester, String key) =>
    tester.getRect(find.byKey(Key(key)));

void main() {
  setUpAll(loadAppFonts);

  group('PlaylistGrid on a wide page', () {
    test('columnsFor: as many cards of 180 as fit, 16 apart, 2 to 6', () {
      expect(PlaylistGrid.columnsFor(300), 2);
      expect(PlaylistGrid.columnsFor(560), 2);
      expect(PlaylistGrid.columnsFor(572), 3);
      expect(PlaylistGrid.columnsFor(616), 3);
      expect(PlaylistGrid.columnsFor(856), 4);
      expect(PlaylistGrid.columnsFor(1112), 5);
      expect(PlaylistGrid.columnsFor(1240), 6);
      expect(PlaylistGrid.columnsFor(3000), 6);
    });

    testWidgets('4 columns 16 apart; a short last row keeps the widths', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(
          Align(
            alignment: Alignment.topLeft,
            child: PlaylistGrid(
              columns: 4,
              spacing: 16,
              children: [for (var i = 0; i < 6; i++) _box('$i', 100.0 + i)],
            ),
          ),
        ),
      );

      // (800 - 3 x 16) / 4 = 188.
      expect(_rect(tester, '0'), const Rect.fromLTWH(0, 0, 188, 100));
      expect(_rect(tester, '1'), const Rect.fromLTWH(204, 0, 188, 101));
      expect(_rect(tester, '3'), const Rect.fromLTWH(612, 0, 188, 103));
      // The second row starts 16 under the highest card of the first one.
      expect(_rect(tester, '4'), const Rect.fromLTWH(0, 119, 188, 104));
      expect(_rect(tester, '5'), const Rect.fromLTWH(204, 119, 188, 105));
    });
  });

  group('PlaylistGrid with equal heights', () {
    Widget grid({required bool equalHeight}) => _page(
      Align(
        alignment: Alignment.topLeft,
        child: PlaylistGrid(
          columns: 3,
          spacing: 16,
          equalHeight: equalHeight,
          children: [
            for (final (i, height) in const [100.0, 140.0, 120.0, 90.0].indexed)
              ColoredBox(
                color: Colors.red,
                child: SizedBox(key: Key('$i'), height: height),
              ),
          ],
        ),
      ),
    );

    testWidgets('the slots keep their width, and the next row starts under the '
        'highest card', (tester) async {
      await tester.pumpWidget(grid(equalHeight: true));

      // (800 - 2 x 16) / 3 = 256 for each slot of 3.
      expect(_rect(tester, '0').width, 256);
      expect(_rect(tester, '3').width, 256);
      expect(_rect(tester, '3').top, 140 + 16);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the cards stretch to the row (a card that fills its slot)', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(
          Align(
            alignment: Alignment.topLeft,
            child: PlaylistGrid(
              columns: 2,
              spacing: 16,
              equalHeight: true,
              children: const [
                DecoratedBox(
                  key: Key('short'),
                  decoration: BoxDecoration(color: Colors.red),
                  child: SizedBox(height: 60),
                ),
                DecoratedBox(
                  key: Key('tall'),
                  decoration: BoxDecoration(color: Colors.blue),
                  child: SizedBox(height: 90),
                ),
              ],
            ),
          ),
        ),
      );

      expect(_rect(tester, 'short').height, 90);
      expect(_rect(tester, 'tall').height, 90);
    });

    testWidgets('by default each card is as high as its content (Figma)', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(
          Align(
            alignment: Alignment.topLeft,
            child: PlaylistGrid(
              children: const [
                DecoratedBox(
                  key: Key('short'),
                  decoration: BoxDecoration(color: Colors.red),
                  child: SizedBox(height: 60),
                ),
                DecoratedBox(
                  key: Key('tall'),
                  decoration: BoxDecoration(color: Colors.blue),
                  child: SizedBox(height: 90),
                ),
              ],
            ),
          ),
        ),
      );

      expect(_rect(tester, 'short').height, 60);
      expect(_rect(tester, 'tall').height, 90);
    });
  });

  group('SharedPlaylistCard in a grid', () {
    Widget card(String title, {required bool pill, required bool topAligned}) {
      return SharedPlaylistCard(
        key: Key(title),
        title: title,
        curatorName: 'Julian K.',
        everyoneCanEdit: pill,
        metricsText: '12 tracks',
        topAligned: topAligned,
      );
    }

    Future<double> titleTop(
      WidgetTester tester,
      String title, {
      required bool pill,
      required bool topAligned,
    }) async {
      await tester.pumpWidget(
        _page(card(title, pill: pill, topAligned: topAligned), width: 400),
      );
      return tester.getTopLeft(find.text(title)).dy;
    }

    testWidgets('topAligned: the title starts at the same height with the '
        'green pill or without it', (tester) async {
      final withPill = await titleTop(
        tester,
        'Crate',
        pill: true,
        topAligned: true,
      );
      final without = await titleTop(
        tester,
        'Crate',
        pill: false,
        topAligned: true,
      );

      expect(without, withPill);
    });

    testWidgets('by default the words are in the middle of the picture '
        '(Figma): without the pill the title is lower', (tester) async {
      final withPill = await titleTop(
        tester,
        'Crate',
        pill: true,
        topAligned: false,
      );
      final without = await titleTop(
        tester,
        'Crate',
        pill: false,
        topAligned: false,
      );

      expect(without, greaterThan(withPill));
    });
  });

  group('LibraryTabs on a wide page', () {
    testWidgets('the padding puts the first word at the edge of the content', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(
          const LibraryTabs(
            labels: ['Your Playlists', 'Shared With You'],
            selectedIndex: 0,
            padding: 48,
          ),
        ),
      );

      expect(
        tester.getRect(find.byType(LibraryTabs)),
        const Rect.fromLTWH(0, 0, 800, 36),
      );
      expect(tester.getRect(find.text('Your Playlists')).left, 48);
    });
  });

  group('CreatePlaylistPrompt on a wide page', () {
    testWidgets('the button stays 320 wide, in the middle of a wide card', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(const CreatePlaylistPrompt(buttonMaxWidth: 320), width: 700),
      );

      final card = tester.getRect(find.byType(CreatePlaylistPrompt));
      final button = tester.getRect(find.byType(LibraryCyanButton));
      expect(card.width, 700);
      expect(button.width, 320);
      expect(button.center.dx, card.center.dx);
      // The rest of the card is the one of Figma: 236 high.
      expect(card.height, 236);
    });

    testWidgets('in a card narrower than the limit the button is as wide as '
        'the card inside', (tester) async {
      await tester.pumpWidget(
        _page(const CreatePlaylistPrompt(buttonMaxWidth: 320), width: 350),
      );

      expect(tester.getRect(find.byType(LibraryCyanButton)).width, 350 - 48);
    });
  });

  group('RecentlyEditedCard with a bigger collage', () {
    testWidgets('the collage is 88 and the card 8 higher (236)', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(
          const RecentlyEditedCard(
            covers: [],
            title: 'Late Night Synthesis',
            subtitle: 'Collaborative crate · 5 members',
            tracksText: '28 tracks',
            durationText: '1 hr 42 min',
            editedText: 'Edited 2m ago',
            collageSize: 88,
          ),
          width: 500,
        ),
      );

      expect(
        tester.getRect(find.byType(PlaylistCollage)),
        const Rect.fromLTWH(16, 16, 88, 88),
      );
      expect(
        tester.getSize(find.byType(RecentlyEditedCard)),
        const Size(500, 236),
      );
    });
  });
}
