import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/status_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The numbers come from the Pill component of Figma (`17:50961`, `17:52087`,
// `17:50969`): 26 pixels high, and 101, 75 and 115 wide for "Connected",
// "Linked" and "Email verified".

Widget _page(Widget child) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(alignment: Alignment.topLeft, child: child),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('the green pill is 26 high and as wide as Figma says', (
    tester,
  ) async {
    for (final (text, width) in [
      ('Connected', 101.0),
      ('Linked', 75.0),
      ('Email verified', 115.0),
    ]) {
      await tester.pumpWidget(_page(StatusPill.success(text: text)));

      final size = tester.getSize(find.byType(StatusPill));
      expect(size.height, 26, reason: text);
      // Within 1.5 pixels: Figma measures a text a little wider ("Connected"
      // is 1.1 pixels wider there).
      expect(size.width, closeTo(width, 1.5), reason: text);
    }
  });

  testWidgets('the green pill: green text and check on the green tint, fully '
      'round', (tester) async {
    await tester.pumpWidget(_page(StatusPill.success(text: 'Linked')));

    final box = tester.widget<DecoratedBox>(
      find.descendant(
        of: find.byType(StatusPill),
        matching: find.byType(DecoratedBox),
      ),
    );
    final decoration = box.decoration as BoxDecoration;
    expect(decoration.color, AppColors.surfaceSuccessTint);
    expect(decoration.borderRadius, BorderRadius.circular(999));

    final text = tester.widget<Text>(find.text('Linked')).style!;
    expect(text.color, AppColors.statusSuccess);
    expect(text.fontFamily, 'Inter');
    expect(text.fontSize, 12);
    expect(text.fontWeight, FontWeight.w500);

    final icon = tester.widget<SvgPicture>(find.byType(SvgPicture));
    expect(icon.width, 12);
    expect(icon.height, 12);
    expect(icon.bytesLoader.toString(), contains('assets/icons/check.svg'));
    expect(
      icon.colorFilter,
      const ColorFilter.mode(AppColors.statusSuccess, BlendMode.srcIn),
    );
  });

  testWidgets('10 pixels on each side, and 5 between the icon and the text', (
    tester,
  ) async {
    await tester.pumpWidget(_page(StatusPill.success(text: 'Linked')));

    final pill = tester.getRect(find.byType(StatusPill));
    final icon = tester.getRect(find.byType(SvgPicture));
    final text = tester.getRect(find.text('Linked'));
    expect(icon.left - pill.left, 10);
    expect(text.left - icon.right, 5);
    expect(pill.right - text.right, closeTo(10, 0.5));
  });

  testWidgets('an own pill: any colors, a spinner instead of an icon, and no '
      'icon at all', (tester) async {
    await tester.pumpWidget(
      _page(
        const StatusPill(
          background: AppColors.surfaceChip,
          color: AppColors.textSoft,
          text: 'Testing…',
          leading: SizedBox(width: 12, height: 12),
        ),
      ),
    );
    expect(find.text('Testing…'), findsOneWidget);
    expect(tester.getSize(find.byType(StatusPill)).height, 26);

    await tester.pumpWidget(
      _page(
        const StatusPill(
          background: AppColors.surfaceError,
          color: AppColors.textError,
          text: 'No icon',
        ),
      ),
    );
    expect(find.byType(SvgPicture), findsNothing);
    final text = tester.getRect(find.text('No icon'));
    final pill = tester.getRect(find.byType(StatusPill));
    expect(text.left - pill.left, 10);
  });

  testWidgets('a text that is too long for the space ends with "…" (no '
      'overflow), and a short one is not changed', (tester) async {
    final long = 'A genre with a very long name ' * 4;
    await tester.pumpWidget(
      _page(
        SizedBox(
          width: 200,
          child: StatusPill(
            background: AppColors.surfaceChip,
            color: AppColors.textSoft,
            text: long,
            leading: const StatusPillIcon(
              'assets/icons/x.svg',
              AppColors.textSoft,
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    // The pill fills the 200 pixels it has, with the icon, 10 + 12 + 5 on the
    // left, and 10 on the right.
    final pill = tester.getRect(find.byType(StatusPill));
    expect(pill.width, 200);
    expect(pill.height, 26);
    final text = tester.widget<Text>(find.text(long));
    expect(text.maxLines, 1);
    expect(text.overflow, TextOverflow.ellipsis);
    expect(tester.getRect(find.text(long)).right, lessThanOrEqualTo(190));

    await tester.pumpWidget(_page(StatusPill.success(text: 'Linked')));
    expect(tester.getSize(find.byType(StatusPill)).width, closeTo(75, 1.5));
  });

  testWidgets('liveRegion tells a screen reader about a new result', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _page(StatusPill.success(text: 'Connected', liveRegion: true)),
    );
    expect(
      tester.getSemantics(find.text('Connected')),
      isSemantics(label: 'Connected', isLiveRegion: true),
    );
    handle.dispose();

    final quiet = tester.ensureSemantics();
    await tester.pumpWidget(_page(StatusPill.success(text: 'Linked')));
    expect(
      tester.getSemantics(find.text('Linked')),
      isNot(isSemantics(isLiveRegion: true)),
    );
    quiet.dispose();
  });
}
