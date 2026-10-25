import 'package:app/app/theme/app_colors.dart';
import 'package:app/features/events/review_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';

// The frame of the cards of the review page (mini phase 4.11). Figma: the cards `1:305`,
// `1:345` and `1:393`: the text-field color, corners of 12, a line of 1 in the raised
// color at 40 percent that is drawn over the card (it takes no room).

void main() {
  const shadow = BoxShadow(color: Color(0xFF123456), blurRadius: 3);

  Widget card({double height = 100}) {
    return ReviewCard(
      shadows: const [shadow],
      child: SizedBox(height: height),
    );
  }

  testWidgets('the content has the whole card: the line takes no room', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(card(height: 120)));

    expect(tester.getSize(find.byType(ReviewCard)), const Size(350, 120));
  });

  testWidgets(
    'has the text-field color, corners of 12 and the shadow it is given',
    (tester) async {
      await tester.pumpWidget(cardPage(card()));

      final box = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(ReviewCard),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final decoration = box.decoration as BoxDecoration;
      expect(decoration.color, AppColors.surfaceTextField);
      expect(decoration.borderRadius, BorderRadius.circular(12));
      expect(decoration.boxShadow, const [shadow]);
    },
  );

  testWidgets(
    'the line is 1 wide, the raised color at 40 percent, in front of the '
    'content',
    (tester) async {
      await tester.pumpWidget(cardPage(card()));

      final front = tester
          .widgetList<DecoratedBox>(
            find.descendant(
              of: find.byType(ReviewCard),
              matching: find.byType(DecoratedBox),
            ),
          )
          .singleWhere((box) => box.position == DecorationPosition.foreground);
      final decoration = front.decoration as BoxDecoration;
      final side = (decoration.border! as Border).top;
      expect(side.width, 1);
      expect(side.color, AppColors.surfaceRaised.withValues(alpha: 0.4));
      expect(decoration.borderRadius, BorderRadius.circular(12));
    },
  );

  testWidgets('cuts what is bigger than the card at its round corners', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(card()));

    final clip = tester.widget<ClipRRect>(
      find.descendant(
        of: find.byType(ReviewCard),
        matching: find.byType(ClipRRect),
      ),
    );
    expect(clip.borderRadius, BorderRadius.circular(12));
  });
}
