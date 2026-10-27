import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/app_switch.dart';
import 'package:app/shared/widgets/switch_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// A line with a title, a sentence and a switch (mini phase 5.7): Figma `17:52435`, 318 wide,
// 12 between the words and the switch; the title Inter Medium 14 (a line of 22), the sentence
// Inter Regular 12 (a line of 18) 4 under it.

Widget _row({bool value = true, ValueChanged<bool>? onChanged}) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 318,
          child: SwitchRow(
            title: 'Public playlist',
            subtitle: 'Everyone can find and listen.',
            value: value,
            onChanged: onChanged,
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('SwitchRow', () {
    testWidgets('is 44 high; the switch is at the right end, in the middle', (
      tester,
    ) async {
      await tester.pumpWidget(_row());

      expect(
        tester.getRect(find.byType(SwitchRow)),
        const Rect.fromLTWH(0, 0, 318, 44),
      );
      expect(
        tester.getRect(find.byType(AppSwitch)),
        const Rect.fromLTWH(274, 10, 44, 24),
      );
    });

    testWidgets('the title is 22 high, the sentence 18 high, 4 under it', (
      tester,
    ) async {
      await tester.pumpWidget(_row());

      final title = tester.getRect(find.text('Public playlist'));
      final line = tester.getRect(find.text('Everyone can find and listen.'));
      expect(title.topLeft, Offset.zero);
      expect(title.height, 22);
      expect(line.left, 0);
      expect(line.top, 26);
      expect(line.height, 18);
    });

    testWidgets('the styles of the two texts', (tester) async {
      await tester.pumpWidget(_row());

      final title = styleOf(tester, 'Public playlist');
      expect(title.fontSize, 14);
      expect(title.fontWeight, FontWeight.w500);
      expect(title.color, AppColors.textPrimary);
      final line = styleOf(tester, 'Everyone can find and listen.');
      expect(line.fontSize, 12);
      expect(line.fontWeight, FontWeight.w400);
      expect(line.color, AppColors.textSoft);
    });

    testWidgets('the words keep 12 away from the switch when they are long', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 318,
                child: SwitchRow(
                  title: 'Title ' * 20,
                  subtitle: 'Line ' * 30,
                  value: true,
                  onChanged: (_) {},
                ),
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      final words = tester.getRect(find.text('Title ' * 20));
      expect(
        tester.getRect(find.byType(AppSwitch)).left - words.right,
        closeTo(12, 0.5),
      );
    });

    testWidgets('a tap on the words, the sentence, the switch or the empty '
        'space changes it: the value that is not the current one', (
      tester,
    ) async {
      final seen = <bool>[];
      await tester.pumpWidget(_row(value: true, onChanged: seen.add));

      await tester.tap(find.text('Public playlist'));
      await tester.tap(find.text('Everyone can find and listen.'));
      await tester.tap(find.byType(AppSwitch));
      await tester.tapAt(const Offset(200, 5));

      expect(seen, [false, false, false, false]);
    });

    testWidgets('the ripple of a tap has corners of 8', (tester) async {
      await tester.pumpWidget(_row(onChanged: (_) {}));

      expect(
        tester.widget<InkWell>(find.byType(InkWell)).borderRadius,
        BorderRadius.circular(8),
      );
    });

    testWidgets('off: a tap gives true', (tester) async {
      final seen = <bool>[];
      await tester.pumpWidget(_row(value: false, onChanged: seen.add));

      await tester.tap(find.byType(SwitchRow));

      expect(seen, [true]);
    });

    testWidgets('with no onChanged a tap does nothing, and the switch is drawn '
        'the same', (tester) async {
      await tester.pumpWidget(_row(onChanged: null));

      await tester.tap(find.byType(SwitchRow));
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.byType(AppSwitch), findsOneWidget);
    });

    testWidgets('a screen reader hears one switch: the title and the '
        'sentence, and whether it is on', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_row(value: true, onChanged: (_) {}));

      final label = 'Public playlist. Everyone can find and listen.';
      expect(find.bySemanticsLabel(label), findsOneWidget);
      expect(
        tester.getSemantics(find.bySemanticsLabel(label)),
        isSemantics(
          label: label,
          hasToggledState: true,
          isToggled: true,
          hasTapAction: true,
        ),
      );

      await tester.pumpWidget(_row(value: false, onChanged: (_) {}));
      expect(
        tester.getSemantics(find.bySemanticsLabel(label)),
        isSemantics(
          label: label,
          hasToggledState: true,
          isToggled: false,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets(
      'with no onChanged there is no tap action for a screen reader',
      (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(_row(onChanged: null));

        expect(
          tester.getSemantics(find.bySemanticsLabel(RegExp('Public playlist'))),
          isNot(isSemantics(hasTapAction: true)),
        );
        handle.dispose();
      },
    );
  });
}
