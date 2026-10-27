import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/features/playlists/library_intro.dart';
import 'package:app/features/playlists/new_playlist_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The title block of the Library (mini phase 5.4): Figma `1:2097`, 350 x 42 — the title
// of 24, the line of 18 under it, and the button of 36 in the middle of the 42.

Widget _intro({
  String title = 'Crate Library',
  String subtitle = '14 curated lists · 4 collaborative',
  VoidCallback? onNewPlaylist,
}) {
  return cardPage(
    LibraryIntro(
      title: title,
      subtitle: subtitle,
      onNewPlaylist: onNewPlaylist,
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('LibraryIntro', () {
    testWidgets('is 350 x 42', (tester) async {
      await tester.pumpWidget(_intro());

      expect(
        tester.getRect(find.byType(LibraryIntro)),
        const Rect.fromLTWH(0, 0, 350, 42),
      );
    });

    testWidgets('the title is 24 high; the line is 18 high, right under it', (
      tester,
    ) async {
      await tester.pumpWidget(_intro());

      final title = tester.getRect(find.text('Crate Library'));
      final line = tester.getRect(
        find.text('14 curated lists · 4 collaborative'),
      );
      expect(title.topLeft, Offset.zero);
      expect(title.height, 24);
      expect(line.left, 0);
      expect(line.top, 24);
      expect(line.height, 18);
    });

    testWidgets('the words have the styles of Figma', (tester) async {
      await tester.pumpWidget(_intro());

      final title = styleOf(tester, 'Crate Library');
      expect(title.fontFamily, AppText.title18.fontFamily);
      expect(title.fontSize, 18);
      expect(title.fontWeight, FontWeight.w600);
      expect(title.height, closeTo(24 / 18, 0.0001));
      expect(title.letterSpacing, -0.09);
      expect(title.color, AppText.title18.color);

      final line = styleOf(tester, '14 curated lists · 4 collaborative');
      expect(line.fontSize, 12);
      expect(line.color, AppColors.textSoft);
      expect(line.height, closeTo(18 / 12, 0.0001));
      expect(line.letterSpacing, 0.12);
    });

    testWidgets('the button is at the right edge, in the middle of the 42', (
      tester,
    ) async {
      await tester.pumpWidget(_intro());

      final button = tester.getRect(find.byType(NewPlaylistButton));
      expect(button.right, 350);
      expect(button.top, 3);
      expect(button.height, 36);
    });

    testWidgets('the button calls onNewPlaylist', (tester) async {
      var taps = 0;
      await tester.pumpWidget(_intro(onNewPlaylist: () => taps++));

      await tester.tap(find.byType(NewPlaylistButton));

      expect(taps, 1);
    });

    testWidgets('an empty line (while the playlists load) keeps the block 42 '
        'high: the page does not move when the words come', (tester) async {
      await tester.pumpWidget(_intro(subtitle: ''));

      expect(tester.getSize(find.byType(LibraryIntro)).height, 42);
      expect(tester.getRect(find.byType(NewPlaylistButton)).top, 3);
    });

    testWidgets('long words are cut with … and nothing overflows', (
      tester,
    ) async {
      await tester.pumpWidget(_intro(title: 'A' * 200, subtitle: 'B ' * 100));

      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(LibraryIntro)).height, 42);
      final button = tester.getRect(find.byType(NewPlaylistButton));
      expect(button.right, 350);
      // The words are cut with … and keep 12 away from the button.
      final title = find.text('A' * 200);
      final line = find.text('B ' * 100);
      expect(tester.widget<Text>(title).overflow, TextOverflow.ellipsis);
      expect(tester.widget<Text>(line).overflow, TextOverflow.ellipsis);
      expect(button.left - tester.getRect(title).right, 12);
      expect(button.left - tester.getRect(line).right, 12);
    });
  });
}
