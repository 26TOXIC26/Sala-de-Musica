import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/secondary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The width of a text needs the real fonts (see `loadAppFonts`), so the checks
// of the kind `compact` that are about widths are here, apart from the other
// kinds. The look of the kind (size, colors, shadow) is in
// `secondary_button_test.dart`.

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
              // Half of the 318 pixels of a card, less half of the 8 between the
              // two buttons.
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

    // The text has all its letters: its box is as wide as the text itself.
    final text = tester.widget<Text>(find.text('Privacy Controls'));
    final painter = TextPainter(
      text: TextSpan(text: 'Privacy Controls', style: text.style),
      textDirection: TextDirection.ltr,
    )..layout();
    final box = tester.getRect(find.text('Privacy Controls'));
    expect(box.width, closeTo(painter.width, 0.5));
    expect(painter.didExceedMaxLines, isFalse);
    // Figma: the text of this button is 114 pixels wide.
    expect(box.width, closeTo(114, 3));

    // The icon, the gap of 6 and the text are centered, and there are 8 pixels
    // (at least) between them and the edges.
    final button = tester.getRect(find.byType(FilledButton));
    final icon = tester.getRect(find.byType(SvgPicture));
    expect(icon.left - button.left, greaterThanOrEqualTo(8));
    expect(button.right - box.right, greaterThanOrEqualTo(8));
    expect(box.left - icon.right, 6);
    final free = (icon.left - button.left) - (button.right - box.right);
    expect(free.abs(), lessThan(0.5), reason: 'centered');
  });
}
