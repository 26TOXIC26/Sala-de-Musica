import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/search/adding_to_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The pill "Adding to: ..." of the track search (Figma `17:49452`): 350 x 34.

Future<void> _open(WidgetTester tester, String name, {double width = 350}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: width,
            child: AddingToPill(name: name),
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('it is as wide as the space, and 34 high', (tester) async {
    await _open(tester, 'Sunday Rooftop Session');

    expect(tester.getSize(find.byType(AddingToPill)), const Size(350, 34));
  });

  testWidgets('the chip color, fully round', (tester) async {
    await _open(tester, 'Sunday Rooftop Session');

    final box = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byType(AddingToPill),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    final decoration = box.decoration as BoxDecoration;
    expect(decoration.color, AppColors.surfaceChip);
    expect(decoration.borderRadius, BorderRadius.circular(999));
  });

  testWidgets(
    'the icon is 16, cyan, 12 from the left; the text is 8 after it',
    (tester) async {
      await _open(tester, 'Sunday Rooftop Session');

      final icon = find.byType(SvgPicture);
      expect(tester.getRect(icon), const Rect.fromLTWH(12, 9, 16, 16));
      final picture = tester.widget<SvgPicture>(icon);
      expect(picture.bytesLoader.toString(), contains('list_music_16.svg'));
      expect(
        picture.colorFilter,
        const ColorFilter.mode(AppColors.accentCyan, BlendMode.srcIn),
      );
      final text = find.text('Adding to: Sunday Rooftop Session');
      expect(tester.getTopLeft(text).dx, 36);
      expect(tester.getRect(text).height, 18);
      expect(tester.widget<Text>(text).style!.fontSize, 12);
    },
  );

  testWidgets('a long name ends with "…" on one line', (tester) async {
    await _open(tester, 'A very long name ' * 12);

    final text = tester.widget<Text>(find.textContaining('A very long name'));
    expect(text.maxLines, 1);
    expect(text.overflow, TextOverflow.ellipsis);
    expect(tester.getSize(find.byType(AddingToPill)).height, 34);
    expect(tester.takeException(), isNull);
  });
}
