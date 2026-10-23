import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/small_pill_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The numbers come from the small buttons of the request rows of Figma (`17:49050`)
// and of the people rows (`17:49097`): 32 high, 12 at each side of the text (Inter 12
// with a line of 20), fully round. *Accept* is 66 wide, *Reject* 60, *Add friend* 85.

Widget _page(SmallPillButton button) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(alignment: Alignment.topLeft, child: button),
    ),
  );
}

Material _material(WidgetTester tester) {
  return tester.widget<Material>(
    find.descendant(
      of: find.byType(SmallPillButton),
      matching: find.byType(Material),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('32 high, as wide as the text and 12 at each side', (
    tester,
  ) async {
    for (final (label, width) in [
      ('Accept', 66.0),
      ('Reject', 60.0),
      ('Add friend', 85.0),
    ]) {
      await tester.pumpWidget(
        _page(
          SmallPillButton(
            label: label,
            kind: SmallPillKind.primary,
            onPressed: () {},
          ),
        ),
      );

      final size = tester.getSize(find.byType(SmallPillButton));
      expect(size.height, 32, reason: label);
      // Within 1.5 pixels: Figma measures a text a little wider.
      expect(size.width, closeTo(width, 1.5), reason: label);
      expect(
        tester.getRect(find.text(label)).left,
        closeTo(12, 0.01),
        reason: label,
      );
    }
  });

  testWidgets('primary: cyan, with dark text, Inter Semi Bold 12 and a line of '
      '20', (tester) async {
    await tester.pumpWidget(
      _page(
        SmallPillButton(
          label: 'Accept',
          kind: SmallPillKind.primary,
          onPressed: () {},
        ),
      ),
    );

    expect(_material(tester).color, AppColors.accentCyan);
    final style = tester.widget<Text>(find.text('Accept')).style!;
    expect(style.color, AppColors.textOnPrimary);
    expect(style.fontSize, 12);
    expect(style.fontWeight, FontWeight.w600);
    expect(style.height, closeTo(20 / 12, 0.001));
    expect(tester.getRect(find.text('Accept')).height, 20);
  });

  testWidgets('chip: the dark chip color, light text, Medium', (tester) async {
    await tester.pumpWidget(
      _page(
        SmallPillButton(
          label: 'Reject',
          kind: SmallPillKind.chip,
          onPressed: () {},
        ),
      ),
    );

    expect(_material(tester).color, AppColors.surfaceChip);
    final style = tester.widget<Text>(find.text('Reject')).style!;
    expect(style.color, AppColors.textPrimary);
    expect(style.fontWeight, FontWeight.w500);
    expect((_material(tester).shape! as StadiumBorder).side, BorderSide.none);
  });

  testWidgets('outline: no fill, a line of 1 in cyan, cyan Semi Bold text', (
    tester,
  ) async {
    await tester.pumpWidget(
      _page(
        SmallPillButton(
          label: 'Add friend',
          kind: SmallPillKind.outline,
          onPressed: () {},
        ),
      ),
    );

    expect(_material(tester).color!.a, 0);
    final side = (_material(tester).shape! as StadiumBorder).side;
    expect(side.color, AppColors.accentCyan);
    expect(side.width, 1);
    final style = tester.widget<Text>(find.text('Add friend')).style!;
    expect(style.color, AppColors.accentCyan);
    expect(style.fontWeight, FontWeight.w600);
  });

  testWidgets('a tap calls onPressed', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _page(
        SmallPillButton(
          label: 'Accept',
          kind: SmallPillKind.primary,
          onPressed: () => taps++,
        ),
      ),
    );

    await tester.tap(find.text('Accept'));
    await tester.tapAt(
      tester.getRect(find.byType(SmallPillButton)).topLeft +
          const Offset(16, 4),
    );

    expect(taps, 2);
  });

  testWidgets('without onPressed it is pale (40%) and does nothing', (
    tester,
  ) async {
    await tester.pumpWidget(
      _page(
        const SmallPillButton(
          label: 'Accept',
          kind: SmallPillKind.primary,
          onPressed: null,
        ),
      ),
    );

    expect(
      tester
          .widget<Opacity>(
            find.descendant(
              of: find.byType(SmallPillButton),
              matching: find.byType(Opacity),
            ),
          )
          .opacity,
      0.4,
    );
    expect(tester.widget<InkWell>(find.byType(InkWell)).onTap, isNull);
  });

  testWidgets('an active button is not pale', (tester) async {
    await tester.pumpWidget(
      _page(
        SmallPillButton(
          label: 'Accept',
          kind: SmallPillKind.primary,
          onPressed: () {},
        ),
      ),
    );

    expect(
      tester
          .widget<Opacity>(
            find.descendant(
              of: find.byType(SmallPillButton),
              matching: find.byType(Opacity),
            ),
          )
          .opacity,
      1,
    );
  });

  testWidgets('a screen reader finds a button with the text', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _page(
        SmallPillButton(
          label: 'Accept',
          kind: SmallPillKind.primary,
          onPressed: () {},
        ),
      ),
    );

    expect(
      tester.getSemantics(find.text('Accept')),
      isSemantics(label: 'Accept', isButton: true, hasTapAction: true),
    );
    handle.dispose();
  });
}
