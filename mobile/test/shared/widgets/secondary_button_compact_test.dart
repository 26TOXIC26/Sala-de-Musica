import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/secondary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('only 8 pixels at the sides, so the longest text of the Profile '
      'card (Privacy Controls) fits in half of the card', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 155,
              child: SecondaryButton(
                kind: SecondaryButtonKind.compact,
                label: 'Privacy Controls',
                iconAsset: 'assets/icons/shield.svg',
                letterSpacing: 0.14,
                onPressed: () {},
              ),
            ),
          ),
        ),
      ),
    );

    final text = tester.widget<Text>(find.text('Privacy Controls'));
    final painter = TextPainter(
      text: TextSpan(text: 'Privacy Controls', style: text.style),
      textDirection: TextDirection.ltr,
    )..layout();
    final box = tester.getRect(find.text('Privacy Controls'));
    expect(box.width, closeTo(painter.width, 0.5));
    expect(painter.didExceedMaxLines, isFalse);
    expect(box.width, closeTo(114, 3));

    final button = tester.getRect(find.byType(FilledButton));
    final icon = tester.getRect(find.byType(SvgPicture));
    expect(icon.left - button.left, greaterThanOrEqualTo(8));
    expect(button.right - box.right, greaterThanOrEqualTo(8));
    expect(box.left - icon.right, 6);
    final free = (icon.left - button.left) - (button.right - box.right);
    expect(free.abs(), lessThan(0.5), reason: 'centered');
  });
}
