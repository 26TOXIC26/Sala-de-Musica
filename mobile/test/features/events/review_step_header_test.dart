import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/features/events/review_step_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The top block of the review page (mini phase 4.11). The numbers come from the Figma
// frame "Music Room — Create Room Review" (`1:286`), block `1:290`: 350 x 105.

const _sentence =
    'Verify democratic voting governance, physical hardware anchor, and '
    'access perimeter before going live.';

Widget _header({int step = 2, String sentence = _sentence}) {
  return ReviewStepHeader(step: step, sentence: sentence);
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets(
    'is 350 x 105 with a sentence of two lines (4, 16, 4, 4, 8, 30, 39)',
    (tester) async {
      await tester.pumpWidget(cardPage(_header()));

      expect(
        tester.getRect(find.byType(ReviewStepHeader)),
        const Rect.fromLTWH(0, 0, 350, 106),
      );
    },
  );

  testWidgets('STEP 2 OF 2 is at the left, 4 down, in capital letters', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(_header()));

    final rect = tester.getRect(find.text('STEP 2 OF 2'));
    expect(rect.left, 0);
    expect(rect.top, 4);
    expect(rect.height, 16);
  });

  testWidgets(
    'STEP 2 OF 2 is Inter SemiBold 12, a line of 16, tracking 1.2, cyan',
    (tester) async {
      await tester.pumpWidget(cardPage(_header()));

      final style = styleOf(tester, 'STEP 2 OF 2');
      expect(style.fontFamily, AppText.bodyFont);
      expect(style.fontWeight, FontWeight.w600);
      expect(style.fontSize, 12);
      expect(style.height, closeTo(16 / 12, 0.001));
      expect(style.letterSpacing, 1.2);
      expect(style.color, AppColors.actionPrimary);
    },
  );

  testWidgets(
    'the caption is at the right edge, Inter SemiBold 14, a line of 16, '
    'tracking 0.28, soft',
    (tester) async {
      await tester.pumpWidget(cardPage(_header()));

      final rect = tester.getRect(find.text('Review & Broadcast'));
      expect(rect.right, 350);
      expect(rect.top, 4);
      expect(rect.height, 16);
      final style = styleOf(tester, 'Review & Broadcast');
      expect(style.fontWeight, FontWeight.w600);
      expect(style.fontSize, 14);
      expect(style.height, closeTo(16 / 14, 0.001));
      expect(style.letterSpacing, 0.28);
      expect(style.color, AppColors.textSoft);
    },
  );

  testWidgets(
    'the bar is 4 high at y 24, full at step 2 of 2, cyan on the chip '
    'color',
    (tester) async {
      await tester.pumpWidget(cardPage(_header()));

      final track = find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).color == AppColors.surfaceChip,
      );
      expect(tester.getRect(track), const Rect.fromLTWH(0, 24, 350, 4));
      final fill = find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).color ==
                AppColors.actionPrimary,
      );
      expect(tester.getRect(fill), const Rect.fromLTWH(0, 24, 350, 4));
    },
  );

  testWidgets('at step 1 of 2 the bar is half full', (tester) async {
    await tester.pumpWidget(cardPage(_header(step: 1)));

    final fill = find.byWidgetPredicate(
      (widget) =>
          widget is DecoratedBox &&
          widget.decoration is BoxDecoration &&
          (widget.decoration as BoxDecoration).color == AppColors.actionPrimary,
    );
    expect(tester.getSize(fill).width, 175);
  });

  testWidgets('the heading is at y 36: Plus Jakarta SemiBold 22, a line of 30, '
      'tracking -0.55', (tester) async {
    await tester.pumpWidget(cardPage(_header()));

    final rect = tester.getRect(find.text('Review Room Architecture'));
    expect(rect.top, 36);
    expect(rect.height, 30);
    final style = styleOf(tester, 'Review Room Architecture');
    expect(style.fontFamily, AppText.titleFont);
    expect(style.fontWeight, FontWeight.w600);
    expect(style.fontSize, 22);
    expect(style.height, closeTo(30 / 22, 0.001));
    expect(style.letterSpacing, -0.55);
    expect(style.color, AppColors.textPrimary);
  });

  testWidgets(
    'the sentence is under the heading: Inter Regular 12, a line of 19.5, '
    'tracking 0.12, soft',
    (tester) async {
      await tester.pumpWidget(cardPage(_header()));

      final rect = tester.getRect(find.text(_sentence));
      expect(rect.top, 66);
      // Two lines of 19.5; Flutter rounds the paragraph up to 40.
      expect(rect.height, 40);
      final style = styleOf(tester, _sentence);
      expect(style.fontWeight, FontWeight.w400);
      expect(style.fontSize, 12);
      expect(style.height, closeTo(19.5 / 12, 0.001));
      expect(style.letterSpacing, 0.12);
      expect(style.color, AppColors.textSoft);
    },
  );

  testWidgets('a screen reader hears the step line as one sentence', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(cardPage(_header()));

    expect(
      find.bySemanticsLabel('Step 2 of 2. Review & Broadcast'),
      findsOneWidget,
    );
    handle.dispose();
  });

  test('a step that is after the last one is refused', () {
    expect(
      () => ReviewStepHeader(step: 3, sentence: 'x'),
      throwsA(isA<AssertionError>()),
    );
    expect(
      () => ReviewStepHeader(total: 0, step: 0, sentence: 'x'),
      throwsA(isA<AssertionError>()),
    );
  });

  group('more checks from the break run (4.11)', () {
    testWidgets('with no numbers it is step 2 of 2 with its own words', (
      tester,
    ) async {
      await tester.pumpWidget(
        cardPage(const ReviewStepHeader(sentence: 'A sentence.')),
      );

      expect(find.text('STEP 2 OF 2'), findsOneWidget);
      expect(find.text('Review & Broadcast'), findsOneWidget);
      expect(find.text('Review Room Architecture'), findsOneWidget);
    });

    testWidgets('step 0 is allowed: the bar is empty', (tester) async {
      await tester.pumpWidget(cardPage(_header(step: 0)));

      expect(find.text('STEP 0 OF 2'), findsOneWidget);
      final fill = find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).color ==
                AppColors.actionPrimary,
      );
      expect(tester.getSize(fill).width, 0);
    });

    testWidgets('the heading and the sentence start at the left edge', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_header()));

      expect(tester.getRect(find.text('Review Room Architecture')).left, 0);
      expect(tester.getRect(find.text(_sentence)).left, 0);
    });

    testWidgets('a long caption stays on one line, 12 after the step words', (
      tester,
    ) async {
      await tester.pumpWidget(
        cardPage(
          ReviewStepHeader(
            caption: 'A very long caption that cannot fit ' * 3,
            sentence: 'x',
          ),
        ),
      );

      final step = tester.getRect(find.text('STEP 2 OF 2'));
      final caption = tester.getRect(
        find.textContaining('A very long caption'),
      );
      expect(caption.height, 16);
      expect(caption.left - step.right, 12);
      expect(caption.right, 350);
      final text = tester.widget<Text>(
        find.textContaining('A very long caption'),
      );
      expect(text.maxLines, 1);
      expect(text.overflow, TextOverflow.ellipsis);
    });
  });
}
