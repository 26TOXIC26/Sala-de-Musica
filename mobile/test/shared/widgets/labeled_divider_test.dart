import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/labeled_divider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// The numbers come from the "Divider" row of the Register page of Figma
// (`17:48587`).

Widget _page() {
  return MaterialApp(
    theme: AppTheme.dark,
    home: const Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 350,
          child: LabeledDivider(label: 'OR CONNECT WITH'),
        ),
      ),
    ),
  );
}

/// The two lines: boxes with the "raised" color.
Finder _rules() {
  return find.byWidgetPredicate(
    (widget) => widget is ColoredBox && widget.color == AppColors.surfaceRaised,
  );
}

void main() {
  testWidgets('is as wide as the space it has and 15 high', (tester) async {
    await tester.pumpWidget(_page());

    expect(tester.getSize(find.byType(LabeledDivider)), const Size(350, 15));
  });

  testWidgets(
    'has a line of 1 pixel on each side of the text, 14 pixels away',
    (tester) async {
      await tester.pumpWidget(_page());

      final rules = _rules();
      expect(rules, findsNWidgets(2));
      final left = rules.at(0);
      final right = rules.at(1);
      final text = find.text('OR CONNECT WITH');

      expect(tester.getSize(left).height, 1);
      expect(tester.getSize(right).height, 1);
      // The two lines are equal, and they take the space that the text leaves.
      final lineWidth = tester.getSize(left).width;
      expect(tester.getSize(right).width, lineWidth);
      expect(
        lineWidth * 2 + 28 + tester.getSize(text).width,
        closeTo(350, 0.001),
      );
      // Left line, 14, text, 14, right line.
      expect(tester.getTopRight(left).dx + 14, tester.getTopLeft(text).dx);
      expect(tester.getTopRight(text).dx + 14, tester.getTopLeft(right).dx);
    },
  );

  testWidgets('the text is the label style, in the soft text color', (
    tester,
  ) async {
    await tester.pumpWidget(_page());

    final style = tester.widget<Text>(find.text('OR CONNECT WITH')).style!;
    expect(style.color, AppColors.textSoft);
    expect(style.fontFamily, 'Inter');
    expect(style.fontSize, 12);
    expect(style.fontWeight, FontWeight.w500);
    expect(style.letterSpacing, 0.6);
    // A line of 15 pixels (Figma: "Auto").
    expect(style.height! * style.fontSize!, closeTo(15, 0.001));
  });

  testWidgets('the lines are on the middle of the text', (tester) async {
    await tester.pumpWidget(_page());

    final textCenter = tester.getCenter(find.text('OR CONNECT WITH')).dy;
    for (var i = 0; i < 2; i++) {
      expect(tester.getCenter(_rules().at(i)).dy, closeTo(textCenter, 0.51));
    }
  });

  testWidgets('the Welcome page can change the color of the text and the gap', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: const Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 350,
              child: LabeledDivider(
                label: 'OR CONNECT WITH',
                color: AppColors.textMuted,
                gap: 16,
              ),
            ),
          ),
        ),
      ),
    );

    expect(
      tester.widget<Text>(find.text('OR CONNECT WITH')).style!.color,
      AppColors.textMuted,
    );
    // 16 pixels between the text and each line.
    final text = tester.getRect(find.text('OR CONNECT WITH'));
    final rules = _rules();
    expect(text.left - tester.getRect(rules.at(0)).right, closeTo(16, 0.01));
    expect(tester.getRect(rules.at(1)).left - text.right, closeTo(16, 0.01));
  });
}
