import 'package:app/app/theme/app_colors.dart';
import 'package:app/features/playlists/library_section_heading.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The small title of a section of the Library (mini phase 5.4): Figma `1:2122`. An icon
// (here the laptop with a check, 16.5 x 13.5), 4, and the words in capitals (Inter Semi
// Bold 14, a line of 20, tracking 0.35).

Widget _heading({Widget? trailing, String text = 'RECENTLY EDITED'}) {
  return cardPage(
    LibrarySectionHeading(
      text: text,
      iconAsset: 'assets/icons/laptop_check_17.svg',
      iconSize: const Size(16.5, 13.5),
      trailing: trailing,
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('LibrarySectionHeading', () {
    testWidgets('is 20 high (the line of the words)', (tester) async {
      await tester.pumpWidget(_heading());

      expect(tester.getSize(find.byType(LibrarySectionHeading)).height, 20);
    });

    testWidgets('the icon is 16.5 x 13.5, cyan; the words start 4 after it', (
      tester,
    ) async {
      await tester.pumpWidget(_heading());

      final icon = tester.getRect(iconNamed('laptop_check_17.svg'));
      expectSize(tester, iconNamed('laptop_check_17.svg'), 16.5, 13.5);
      expect(icon.left, 0);
      expect(icon.center.dy, closeTo(10, 0.001));
      expect(
        iconColor(tester, 'laptop_check_17.svg'),
        const ColorFilter.mode(AppColors.actionPrimary, BlendMode.srcIn),
      );
      expect(
        tester.getRect(find.text('RECENTLY EDITED')).left - icon.right,
        closeTo(4, 0.001),
      );
    });

    testWidgets('the words have the style of Figma', (tester) async {
      await tester.pumpWidget(_heading());

      final style = styleOf(tester, 'RECENTLY EDITED');
      expect(style.fontSize, 14);
      expect(style.fontWeight, FontWeight.w600);
      expect(style.height, closeTo(20 / 14, 0.0001));
      expect(style.letterSpacing, 0.35);
      expect(style.color, AppColors.textPrimary);
    });

    testWidgets('without an icon the words start at x 0', (tester) async {
      await tester.pumpWidget(
        cardPage(const LibrarySectionHeading(text: 'SHARED')),
      );

      expect(tester.getRect(find.text('SHARED')).left, 0);
    });

    testWidgets('a trailing widget is at the right edge', (tester) async {
      await tester.pumpWidget(_heading(trailing: const Text('View all (10)')));

      expect(tester.getRect(find.text('View all (10)')).right, 350);
    });

    testWidgets('long words are cut and nothing overflows', (tester) async {
      await tester.pumpWidget(
        _heading(text: 'WORD ' * 60, trailing: const Text('View all (10)')),
      );

      expect(tester.takeException(), isNull);
      expect(tester.getRect(find.text('View all (10)')).right, 350);
      // One line, cut with …: the words stay 20 high.
      expect(tester.getSize(find.text('WORD ' * 60)).height, 20);
      expect(
        tester.widget<Text>(find.text('WORD ' * 60)).overflow,
        TextOverflow.ellipsis,
      );
    });
  });
}
