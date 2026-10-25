import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/features/events/create_room_step_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The line at the top of the Create Room page (mini phase 4.7). The numbers come from
// the Figma frame "Music Room — Create Room" (`1:1098`), block `1:1101`: 350 x 34,
// 4 above, a line of 16, 8, a bar of 6.

/// The bar: the box of 6 that has a cyan part inside.
Finder _bar() {
  return find.byWidgetPredicate(
    (widget) =>
        widget is DecoratedBox &&
        widget.decoration is BoxDecoration &&
        (widget.decoration as BoxDecoration).color == AppColors.surfaceChip,
  );
}

Finder _fill() {
  return find.byWidgetPredicate(
    (widget) =>
        widget is DecoratedBox &&
        widget.decoration is BoxDecoration &&
        (widget.decoration as BoxDecoration).color == AppColors.actionPrimary,
  );
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('is 350 x 34', (tester) async {
    await tester.pumpWidget(cardPage(const CreateRoomStepBar()));

    expect(
      tester.getRect(find.byType(CreateRoomStepBar)),
      const Rect.fromLTWH(0, 0, 350, 34),
    );
  });

  testWidgets('STEP 1 OF 2 on the left, at y 4, 16 high: Inter SemiBold 12 in '
      'cyan, tracking 1.2', (tester) async {
    await tester.pumpWidget(cardPage(const CreateRoomStepBar()));

    final rect = tester.getRect(find.text('STEP 1 OF 2'));
    expect(rect.left, 0);
    expect(rect.top, 4);
    expect(rect.height, 16);
    final style = tester.widget<Text>(find.text('STEP 1 OF 2')).style!;
    expect(style.fontFamily, AppText.bodyFont);
    expect(style.fontWeight, FontWeight.w600);
    expect(style.fontSize, 12);
    expect(style.height, closeTo(16 / 12, 0.001));
    expect(style.letterSpacing, 1.2);
    expect(style.color, AppColors.actionPrimary);
  });

  testWidgets('the caption is on the right edge: Inter Medium 12, soft, '
      'tracking 0.24', (tester) async {
    await tester.pumpWidget(cardPage(const CreateRoomStepBar()));

    final rect = tester.getRect(find.text('Room Details & Voting Rules'));
    expect(rect.right, 350);
    expect(rect.top, 4);
    expect(rect.height, 16);
    final style = tester
        .widget<Text>(find.text('Room Details & Voting Rules'))
        .style!;
    expect(style.fontWeight, FontWeight.w500);
    expect(style.fontSize, 12);
    expect(style.height, closeTo(16 / 12, 0.001));
    expect(style.letterSpacing, 0.24);
    expect(style.color, AppColors.textSoft);
  });

  testWidgets('the bar is 6 high, 8 under the line, 350 wide, fully round, in '
      'the chip color', (tester) async {
    await tester.pumpWidget(cardPage(const CreateRoomStepBar()));

    expect(tester.getRect(_bar()), const Rect.fromLTWH(0, 28, 350, 6));
    final decoration =
        tester.widget<DecoratedBox>(_bar()).decoration as BoxDecoration;
    expect(decoration.borderRadius, BorderRadius.circular(999));
  });

  testWidgets('at step 1 of 2 the cyan part is half of the bar: 175', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(const CreateRoomStepBar()));

    expect(tester.getRect(_fill()), const Rect.fromLTWH(0, 28, 175, 6));
    final decoration =
        tester.widget<DecoratedBox>(_fill()).decoration as BoxDecoration;
    expect(decoration.borderRadius, BorderRadius.circular(999));
  });

  testWidgets('step 2 of 2 is the whole bar, step 1 of 4 is a quarter', (
    tester,
  ) async {
    await tester.pumpWidget(
      cardPage(const CreateRoomStepBar(step: 2, caption: 'Review')),
    );
    expect(find.text('STEP 2 OF 2'), findsOneWidget);
    expect(find.text('Review'), findsOneWidget);
    expect(tester.getSize(_fill()).width, 350);

    await tester.pumpWidget(
      cardPage(const CreateRoomStepBar(step: 1, total: 4)),
    );
    expect(find.text('STEP 1 OF 4'), findsOneWidget);
    expect(tester.getSize(_fill()).width, 87.5);
  });

  testWidgets('step 0 is an empty bar', (tester) async {
    await tester.pumpWidget(cardPage(const CreateRoomStepBar(step: 0)));

    expect(tester.getSize(_fill()).width, 0);
  });

  testWidgets('a step after the last one is refused', (tester) async {
    expect(
      () => CreateRoomStepBar(step: 3, total: 2),
      throwsA(isA<AssertionError>()),
    );
    expect(() => CreateRoomStepBar(total: 0), throwsA(isA<AssertionError>()));
    // No steps at all makes no bar (a division by zero), also at step 0.
    expect(
      () => CreateRoomStepBar(step: 0, total: 0),
      throwsA(isA<AssertionError>()),
    );
    expect(() => CreateRoomStepBar(step: -1), throwsA(isA<AssertionError>()));
  });

  testWidgets('a screen reader says one sentence, not two texts and a bar', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(cardPage(const CreateRoomStepBar()));

    expect(
      find.bySemanticsLabel('Step 1 of 2. Room Details & Voting Rules'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('STEP 1 OF 2'), findsNothing);
    handle.dispose();
  });

  testWidgets('a long caption is cut with three dots, and STEP stays', (
    tester,
  ) async {
    await tester.pumpWidget(
      cardPage(
        const CreateRoomStepBar(
          caption: 'A very very long caption that has no room at all here',
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    final text = tester.widget<Text>(find.textContaining('A very very long'));
    expect(text.maxLines, 1);
    expect(text.overflow, TextOverflow.ellipsis);
    expect(tester.getRect(find.text('STEP 1 OF 2')).left, 0);
    // At least 12 pixels between the two texts.
    expect(
      tester.getRect(find.textContaining('A very very long')).left -
          tester.getRect(find.text('STEP 1 OF 2')).right,
      12,
    );
  });
}
