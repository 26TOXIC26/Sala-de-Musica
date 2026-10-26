import 'package:app/app/theme/app_colors.dart';
import 'package:app/features/playlists/library_view_all.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The link *View all (10)* at the right of a heading (mini phase 5.5): Figma `1:2190`, 16
// high: the words (Inter Medium 12, a line of 16, tracking 0.24), 2, and an arrow of 4.3 x 7.

Widget _link({VoidCallback? onTap}) {
  return cardPage(
    Align(
      alignment: Alignment.topLeft,
      child: LibraryViewAll(text: 'View all (10)', onTap: onTap),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('LibraryViewAll', () {
    testWidgets('is 16 high; the arrow is 2 after the words', (tester) async {
      await tester.pumpWidget(_link());

      expect(tester.getSize(find.byType(LibraryViewAll)).height, 16);
      final words = tester.getRect(find.text('View all (10)'));
      final arrow = tester.getRect(iconNamed('chevron_right_7.svg'));
      expect(arrow.left - words.right, closeTo(2, 0.001));
      expect(arrow.height, closeTo(7, 0.001));
      expect(arrow.width, closeTo(4.31667, 0.001));
      // Figma: the link is 79.3 wide (73 + 2 + 4.3).
      expect(
        tester.getSize(find.byType(LibraryViewAll)).width,
        closeTo(79.3, 1.5),
      );
    });

    testWidgets('the words and the arrow are the main cyan', (tester) async {
      await tester.pumpWidget(_link());

      final style = styleOf(tester, 'View all (10)');
      expect(style.color, AppColors.actionPrimary);
      expect(style.fontSize, 12);
      expect(style.fontWeight, FontWeight.w500);
      expect(style.height, closeTo(16 / 12, 0.0001));
      expect(style.letterSpacing, 0.24);
      expect(
        iconColor(tester, 'chevron_right_7.svg'),
        const ColorFilter.mode(AppColors.actionPrimary, BlendMode.srcIn),
      );
    });

    testWidgets('a tap calls onTap, also on the arrow; with none nothing '
        'happens', (tester) async {
      var taps = 0;
      await tester.pumpWidget(_link(onTap: () => taps++));
      await tester.tap(find.text('View all (10)'));
      await tester.tap(iconNamed('chevron_right_7.svg'));
      expect(taps, 2);

      await tester.pumpWidget(_link());
      await tester.tap(find.text('View all (10)'));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(taps, 2);
    });

    testWidgets('a tap in the 2 between the words and the arrow counts', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(_link(onTap: () => taps++));

      final words = tester.getRect(find.text('View all (10)'));
      await tester.tapAt(Offset(words.right + 1, words.center.dy));

      expect(taps, 1);
    });

    testWidgets('a screen reader hears one button, View all (10)', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_link(onTap: () {}));

      expect(
        tester.getSemantics(find.bySemanticsLabel('View all (10)')),
        isSemantics(isButton: true, hasTapAction: true),
      );
      handle.dispose();
    });
  });
}
