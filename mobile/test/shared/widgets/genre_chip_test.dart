import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/genre_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The numbers come from the chips of "Signature Genre Palette" on the Profile
// page of Figma (`1:1671`): 24 high, 10 at the sides, 6 between them.

Widget _page(Widget child, {double width = 318}) {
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

void main() {
  setUpAll(loadAppFonts);

  group('GenreChip', () {
    testWidgets('is 24 high, a pill, with 10 pixels at each side of the text', (
      tester,
    ) async {
      await tester.pumpWidget(_page(const Align(child: GenreChip('Soul'))));

      final chip = tester.getRect(find.byType(GenreChip));
      final text = tester.getRect(find.text('Soul'));
      expect(chip.height, 24);
      expect(text.left - chip.left, 10);
      expect(chip.right - text.right, 10);
      expect(text.height, 16);
      final box = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.byType(GenreChip),
          matching: find.byType(DecoratedBox),
        ),
      );
      final decoration = box.decoration as BoxDecoration;
      expect(decoration.color, AppColors.surfaceCard);
      expect(decoration.borderRadius, BorderRadius.circular(999));
    });

    testWidgets('the text is Inter Medium 12 — 16 with a tracking of 0.24', (
      tester,
    ) async {
      await tester.pumpWidget(_page(const Align(child: GenreChip('Soul'))));

      final style = tester.widget<Text>(find.text('Soul')).style!;
      expect(style.fontFamily, AppText.bodyFont);
      expect(style.fontSize, 12);
      expect(style.fontWeight, FontWeight.w500);
      expect(style.height, closeTo(16 / 12, 0.001));
      expect(style.letterSpacing, 0.24);
      expect(style.color, AppColors.textPrimary);
    });
  });

  group('GenreChips', () {
    testWidgets('puts the chips one after the other, 6 apart, in the order of '
        'the list', (tester) async {
      await tester.pumpWidget(
        _page(const GenreChips(['Soul', 'Neo-Psychedelia', 'Deep House'])),
      );

      final soul = tester.getRect(find.widgetWithText(GenreChip, 'Soul'));
      final neo = tester.getRect(
        find.widgetWithText(GenreChip, 'Neo-Psychedelia'),
      );
      expect(soul.left, 0);
      expect(neo.left, closeTo(soul.right + 6, 0.01));
      expect(neo.top, soul.top);
    });

    testWidgets('goes to the next line when there is no room, 6 below', (
      tester,
    ) async {
      // The 3 first chips fill the line of Figma (46 + 122 + 131 + 2 x 6).
      await tester.pumpWidget(
        _page(
          const GenreChips([
            'Soul',
            'Neo-Psychedelia',
            'Japanese City Pop',
            'Deep House',
          ]),
        ),
      );

      final soul = tester.getRect(find.widgetWithText(GenreChip, 'Soul'));
      final deep = tester.getRect(find.widgetWithText(GenreChip, 'Deep House'));
      expect(deep.left, 0);
      expect(deep.top, soul.bottom + 6);
      expect(tester.getSize(find.byType(GenreChips)).height, 24 + 6 + 24);
    });

    testWidgets('no genre: nothing (and no error)', (tester) async {
      await tester.pumpWidget(_page(const GenreChips([])));

      expect(find.byType(GenreChip), findsNothing);
      expect(tester.getSize(find.byType(GenreChips)).height, 0);
    });
  });
}
