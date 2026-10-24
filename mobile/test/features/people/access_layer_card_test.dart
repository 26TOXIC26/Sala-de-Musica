import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/people/access_layer_card.dart';
import 'package:app/shared/widgets/status_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The card of a layer of information (mini phase 2.16). The numbers come from the
// Figma frames "Music Room — Profile (someone else)" (`17:49214`) and "(friend)"
// (`17:49266`): the card is 350 wide and starts at (20, 20) here.

Future<void> _open(
  WidgetTester tester, {
  List<Widget> children = const [],
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 350,
              child: AccessLayerCard(
                iconAsset: 'assets/icons/globe_20.svg',
                iconColor: AppColors.statusSuccess,
                pill: StatusPill.success(text: 'Everyone'),
                title: 'Public information',
                children: children,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('with no content: 16 + the top row (26) + 8 + the title (28) + '
      '16 = 94 high', (tester) async {
    await _open(tester);

    expect(
      tester.getRect(find.byType(AccessLayerCard)),
      const Rect.fromLTWH(20, 20, 350, 94),
    );
  });

  testWidgets('the card is the card color with corners of 12', (tester) async {
    await _open(tester);

    final box = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byType(AccessLayerCard),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    final decoration = box.decoration as BoxDecoration;
    expect(decoration.color, AppColors.surfaceCard);
    expect(decoration.borderRadius, BorderRadius.circular(12));
  });

  testWidgets('the icon is 20, 16 from the corner, in its color; the pill is '
      'at the right edge, on the same row', (tester) async {
    await _open(tester);

    final icon = find.descendant(
      of: find.byType(AccessLayerCard),
      matching: find.byType(SvgPicture),
    );
    // (The row is 26 high: the icon of 20 is in its middle, 3 under the top.)
    expect(tester.getRect(icon.first), const Rect.fromLTWH(36, 39, 20, 20));
    expect(
      tester.widget<SvgPicture>(icon.first).colorFilter,
      const ColorFilter.mode(AppColors.statusSuccess, BlendMode.srcIn),
    );
    final pill = tester.getRect(find.byType(StatusPill));
    expect(pill.right, 354);
    expect(pill.top, 36);
    expect(pill.height, 26);
  });

  testWidgets('the title is 8 under the top row: Title/18 (28 high)', (
    tester,
  ) async {
    await _open(tester);

    final title = tester.getRect(find.text('Public information'));
    expect(title.top, 70);
    expect(title.height, 28);
    final style = tester.widget<Text>(find.text('Public information')).style!;
    expect(style.fontSize, 18);
    expect(style.fontWeight, FontWeight.w600);
  });

  testWidgets('each child is 16 under the one before it', (tester) async {
    await _open(
      tester,
      children: const [SizedBox(height: 22), SizedBox(height: 26)],
    );

    // 98 (end of the title) + 16 = 114, then 22 + 16 = 152.
    expect(
      tester.getRect(find.byType(AccessLayerCard)),
      const Rect.fromLTWH(20, 20, 350, 94 + 16 + 22 + 16 + 26),
    );
  });
}
