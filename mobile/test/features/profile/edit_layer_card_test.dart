import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/profile/edit_layer_card.dart';
import 'package:app/shared/widgets/status_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The frame of the 3 cards of the Edit profile page (Figma `17:48919`, `17:48959`
// and `17:48972`): 350 wide, 16 inside, the heading (the icon, the pill and the
// title), and the parts under it 16 apart. What is inside the cards is tested in
// `edit_profile_form_test.dart`.

final _pill = StatusPill(
  text: 'Pill',
  background: AppColors.surfaceTealTint,
  color: AppColors.accentCyan,
);

Widget _page({
  String title = 'A title',
  List<Widget> children = const [],
  double width = 350,
  Color iconColor = AppColors.accentCyan,
}) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: width,
          child: EditLayerCard(
            iconAsset: 'assets/icons/globe_20.svg',
            iconColor: iconColor,
            pill: _pill,
            title: title,
            children: children,
          ),
        ),
      ),
    ),
  );
}

Finder get _card => find.byType(EditLayerCard);

void main() {
  setUpAll(loadAppFonts);

  testWidgets('a card with no parts: 16, the heading of 26, 8, the title of '
      '28, 16 = 94 high', (tester) async {
    await tester.pumpWidget(_page());

    expect(tester.getSize(_card), const Size(350, 94));
  });

  testWidgets('the card color, round corners of 12 and the shadow of the '
      'cards', (tester) async {
    await tester.pumpWidget(_page());

    final box = tester.widget<DecoratedBox>(
      find.descendant(of: _card, matching: find.byType(DecoratedBox)).first,
    );
    final decoration = box.decoration as BoxDecoration;
    expect(decoration.color, AppColors.surfaceCard);
    expect(decoration.borderRadius, BorderRadius.circular(12));
    expect(decoration.boxShadow, AppShadows.card);
  });

  testWidgets('the icon is 20 x 20 at the top left, in its color, in the '
      'middle of the heading line', (tester) async {
    await tester.pumpWidget(_page(iconColor: AppColors.statusWarning));

    final icon = tester.widget<SvgPicture>(find.byType(SvgPicture));
    expect(icon.bytesLoader.toString(), contains('assets/icons/globe_20.svg'));
    expect(
      icon.colorFilter,
      const ColorFilter.mode(AppColors.statusWarning, BlendMode.srcIn),
    );
    // The line is 26 high (the pill), so the icon of 20 is 3 under its top.
    expect(
      tester.getRect(find.byType(SvgPicture)),
      const Rect.fromLTWH(16, 19, 20, 20),
    );
  });

  testWidgets('the pill is at the top right, 26 high, 16 from the edge', (
    tester,
  ) async {
    await tester.pumpWidget(_page());

    final pill = tester.getRect(find.byType(StatusPill));
    expect(pill.top, 16);
    expect(pill.height, 26);
    expect(pill.right, 350 - 16);
  });

  testWidgets('a card that is less wide keeps the pill at its right edge', (
    tester,
  ) async {
    await tester.pumpWidget(_page(width: 300));

    expect(tester.getRect(find.byType(StatusPill)).right, 300 - 16);
    expect(tester.getSize(_card).width, 300);
  });

  testWidgets('the title is 8 under the heading line: the title style of 18, '
      'tracking -0.5, 28 high', (tester) async {
    await tester.pumpWidget(_page(title: 'Public information'));

    final title = tester.getRect(find.text('Public information'));
    expect(title.topLeft, const Offset(16, 50));
    expect(title.height, 28);
    expect(
      tester.widget<Text>(find.text('Public information')).style,
      AppText.title18,
    );
  });

  testWidgets('the parts are 16 under the title and 16 apart, as wide as the '
      'inside of the card (318)', (tester) async {
    await tester.pumpWidget(
      _page(
        children: const [
          SizedBox(key: Key('one'), height: 40),
          SizedBox(key: Key('two'), height: 20),
        ],
      ),
    );

    // 16 + 26 + 8 + 28 = 78, then 16 and the first part.
    expect(
      tester.getRect(find.byKey(const Key('one'))),
      const Rect.fromLTWH(16, 94, 318, 40),
    );
    expect(
      tester.getRect(find.byKey(const Key('two'))),
      const Rect.fromLTWH(16, 150, 318, 20),
    );
    // The card ends 16 under the last part.
    expect(tester.getSize(_card), const Size(350, 186));
  });

  testWidgets('the parts keep their order', (tester) async {
    await tester.pumpWidget(
      _page(children: const [Text('first'), Text('second'), Text('third')]),
    );

    final tops = [
      for (final text in ['first', 'second', 'third'])
        tester.getTopLeft(find.text(text)).dy,
    ];
    expect([...tops]..sort(), tops);
    expect(tops.toSet().length, 3);
  });
}
