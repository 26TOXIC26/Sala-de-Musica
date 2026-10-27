import 'package:app/app/theme/app_colors.dart';
import 'package:app/shared/widgets/app_switch.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// The switch (mini phase 5.7): Figma `17:52433` (on) and `17:52446` (off): 44 x 24, corners
// all round, 2 inside, a thumb of 20. On: the main cyan, a dark thumb at the right. Off:
// the raised color, a soft thumb at the left.

Widget _switch(bool value) {
  return MaterialApp(
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: AppSwitch(value: value),
      ),
    ),
  );
}

BoxDecoration _track(WidgetTester tester) {
  return tester
          .widget<AnimatedContainer>(find.byType(AnimatedContainer))
          .decoration!
      as BoxDecoration;
}

BoxDecoration _thumb(WidgetTester tester) {
  return tester
          .widget<DecoratedBox>(
            find.descendant(
              of: find.byType(AnimatedAlign),
              matching: find.byType(DecoratedBox),
            ),
          )
          .decoration
      as BoxDecoration;
}

void main() {
  group('AppSwitch', () {
    testWidgets('is 44 x 24', (tester) async {
      await tester.pumpWidget(_switch(true));

      expect(
        tester.getRect(find.byType(AppSwitch)),
        const Rect.fromLTWH(0, 0, 44, 24),
      );
    });

    testWidgets('on: cyan, a dark thumb of 20 at the right, 2 from the edge', (
      tester,
    ) async {
      await tester.pumpWidget(_switch(true));
      await tester.pumpAndSettle();

      expect(_track(tester).color, AppColors.actionPrimary);
      expect(_track(tester).borderRadius, BorderRadius.circular(999));
      expect(_thumb(tester).color, AppColors.textOnPrimary);
      expect(_thumb(tester).shape, BoxShape.circle);
      final thumb = tester.getRect(
        find.descendant(
          of: find.byType(AnimatedAlign),
          matching: find.byType(SizedBox),
        ),
      );
      expect(thumb, const Rect.fromLTWH(22, 2, 20, 20));
    });

    testWidgets('off: the raised color, a soft thumb of 20 at the left', (
      tester,
    ) async {
      await tester.pumpWidget(_switch(false));
      await tester.pumpAndSettle();

      expect(_track(tester).color, AppColors.surfaceRaised);
      expect(_thumb(tester).color, AppColors.textSoft);
      final thumb = tester.getRect(
        find.descendant(
          of: find.byType(AnimatedAlign),
          matching: find.byType(SizedBox),
        ),
      );
      expect(thumb, const Rect.fromLTWH(2, 2, 20, 20));
    });

    testWidgets('the thumb slides when the value changes (not at once)', (
      tester,
    ) async {
      await tester.pumpWidget(_switch(false));
      await tester.pumpAndSettle();
      await tester.pumpWidget(_switch(true));
      await tester.pump(const Duration(milliseconds: 75));

      final thumb = tester.getRect(
        find.descendant(
          of: find.byType(AnimatedAlign),
          matching: find.byType(SizedBox),
        ),
      );
      expect(thumb.left, greaterThan(2));
      expect(thumb.left, lessThan(22));

      await tester.pumpAndSettle();
      expect(
        tester
            .getRect(
              find.descendant(
                of: find.byType(AnimatedAlign),
                matching: find.byType(SizedBox),
              ),
            )
            .left,
        22,
      );
    });

    testWidgets('a screen reader hears nothing from the switch itself (the '
        'row says it)', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_switch(true));

      expect(find.bySemanticsLabel(RegExp('.')), findsNothing);
      handle.dispose();
    });
  });
}
