import 'dart:ui' show CheckedState;

import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/features/events/room_rule_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// One voting rule of the Create Room form (mini phase 4.9). The numbers come from the
// Figma frame "Music Room — Create Room" (`1:1098`), cards `1:1253`, `1:1267` and
// `1:1281`: 350 wide, corners of 12, 14 inside, a radio of 13, then 12, then the text.

const _description =
    'Unrestricted queue submission and voting rights for all guests.';

Widget _card({
  bool selected = false,
  String? tag = 'Open',
  VoidCallback? onTap,
  Widget? extra,
}) {
  return RoomRuleCard(
    title: 'Everyone in Room',
    tag: tag,
    description: _description,
    selected: selected,
    onTap: onTap ?? () {},
    extra: extra,
  );
}

BoxDecoration _decoration(WidgetTester tester) {
  final box = tester.widget<DecoratedBox>(
    find
        .descendant(
          of: find.byType(RoomRuleCard),
          matching: find.byType(DecoratedBox),
        )
        .first,
  );
  return box.decoration as BoxDecoration;
}

void main() {
  setUpAll(loadAppFonts);

  group('the card', () {
    testWidgets('is 350 wide: 14 + the title 20 + 2 + the line + 14', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_card()));

      final rect = tester.getRect(find.byType(RoomRuleCard));
      expect(rect.left, 0);
      expect(rect.width, 350);
      final line = tester.getRect(find.text(_description));
      expect(rect.height, 14 + 20 + 2 + line.height + 14);
    });

    testWidgets('a rule that is not chosen: the text-field color, corners of '
        '12, no shadow', (tester) async {
      await tester.pumpWidget(cardPage(_card()));

      final decoration = _decoration(tester);
      expect(decoration.color, AppColors.surfaceTextField);
      expect(decoration.borderRadius, BorderRadius.circular(12));
      expect(decoration.boxShadow, isNull);
    });

    testWidgets('the rule that is chosen: the card color and the shadow of a '
        'raised card', (tester) async {
      await tester.pumpWidget(cardPage(_card(selected: true)));

      final decoration = _decoration(tester);
      expect(decoration.color, AppColors.surfaceCard);
      expect(decoration.borderRadius, BorderRadius.circular(12));
      expect(decoration.boxShadow, AppShadows.floating);
    });
  });

  group('the texts', () {
    testWidgets('the name is 12 after the radio, at y 14: Inter SemiBold 14, a '
        'line of 20, tracking 0.14', (tester) async {
      await tester.pumpWidget(cardPage(_card()));

      final rect = tester.getRect(find.text('Everyone in Room'));
      expect(rect.left, 14 + 13 + 12);
      expect(rect.top, 14);
      expect(rect.height, 20);
      final style = tester.widget<Text>(find.text('Everyone in Room')).style!;
      expect(style.fontFamily, AppText.bodyFont);
      expect(style.fontWeight, FontWeight.w600);
      expect(style.fontSize, 14);
      expect(style.height, closeTo(20 / 14, 0.001));
      expect(style.letterSpacing, 0.14);
      expect(style.color, AppColors.textPrimary);
    });

    testWidgets('the small word is on the right edge of the text: Inter Medium '
        '12, muted, a line of 16, in the middle of the name', (tester) async {
      await tester.pumpWidget(cardPage(_card()));

      final rect = tester.getRect(find.text('Open'));
      expect(rect.right, 350 - 14);
      expect(rect.height, 16);
      expect(rect.center.dy, 14 + 10);
      final style = tester.widget<Text>(find.text('Open')).style!;
      expect(style.fontWeight, FontWeight.w500);
      expect(style.fontSize, 12);
      expect(style.height, closeTo(16 / 12, 0.001));
      expect(style.letterSpacing, 0.24);
      expect(style.color, AppColors.textMuted);
    });

    testWidgets('with no small word there is only the name', (tester) async {
      await tester.pumpWidget(cardPage(_card(tag: null)));

      expect(find.text('Open'), findsNothing);
      expect(find.text('Everyone in Room'), findsOneWidget);
    });

    testWidgets('the line is 2 under the name: Inter Regular 12, a line of 18, '
        'tracking 0.12, soft', (tester) async {
      await tester.pumpWidget(cardPage(_card()));

      final rect = tester.getRect(find.text(_description));
      expect(rect.left, 14 + 13 + 12);
      expect(rect.top, 14 + 20 + 2);
      final style = tester.widget<Text>(find.text(_description)).style!;
      expect(style.fontWeight, FontWeight.w400);
      expect(style.fontSize, 12);
      expect(style.height, closeTo(18 / 12, 0.001));
      expect(style.letterSpacing, 0.12);
      expect(style.color, AppColors.textSoft);
      // 297 wide: the text goes on a second line, 18 each.
      expect(rect.height, 36);
    });

    testWidgets('a long name stays on one line, with three dots', (
      tester,
    ) async {
      await tester.pumpWidget(
        cardPage(
          RoomRuleCard(
            title: 'A very long name for a rule ' * 6,
            tag: 'Open',
            description: 'x',
            selected: false,
            onTap: () {},
          ),
        ),
      );

      final text = tester.widget<Text>(find.textContaining('A very long name'));
      expect(text.maxLines, 1);
      expect(text.overflow, TextOverflow.ellipsis);
      expect(tester.takeException(), isNull);
      expect(tester.getRect(find.text('Open')).right, 350 - 14);
    });
  });

  group('the radio button', () {
    testWidgets('is 13 x 13, 4 under the top of the text, 14 from the left', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_card()));

      expect(
        tester.getRect(find.byType(RoomRadio)),
        const Rect.fromLTWH(14, 18, 13, 13),
      );
    });

    testWidgets('off: a white disc with a gray line and no dot', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_card()));

      final box = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.byType(RoomRadio),
          matching: find.byType(DecoratedBox),
        ),
      );
      final decoration = box.decoration as BoxDecoration;
      expect(decoration.shape, BoxShape.circle);
      expect(decoration.color, AppColors.radioFill);
      expect((decoration.border! as Border).top.color, AppColors.radioLine);
      expect((decoration.border! as Border).top.width, 1);
      expect(
        find.descendant(
          of: find.byType(RoomRadio),
          matching: find.byType(DecoratedBox),
        ),
        findsOneWidget,
      );
    });

    testWidgets(
      'on: the line is cyan and a cyan dot is in the middle, 1.6 from '
      'the line',
      (tester) async {
        await tester.pumpWidget(cardPage(_card(selected: true)));

        final boxes = find.descendant(
          of: find.byType(RoomRadio),
          matching: find.byType(DecoratedBox),
        );
        expect(boxes, findsNWidgets(2));
        final outer =
            tester.widget<DecoratedBox>(boxes.first).decoration
                as BoxDecoration;
        expect(outer.color, AppColors.radioFill);
        expect((outer.border! as Border).top.color, AppColors.actionPrimary);
        final dot =
            tester.widget<DecoratedBox>(boxes.last).decoration as BoxDecoration;
        expect(dot.color, AppColors.actionPrimary);
        expect(dot.shape, BoxShape.circle);
        // 13 - 1 on each side for the line, then 1.6 on each side.
        final size = tester.getSize(boxes.last);
        expect(size.width, closeTo(13 - 2 - 3.2, 0.001));
        expect(size.height, closeTo(13 - 2 - 3.2, 0.001));
        expect(tester.getCenter(boxes.last), tester.getCenter(boxes.first));
      },
    );
  });

  group('the extra box', () {
    testWidgets('is drawn 12 under the text when the rule is chosen', (
      tester,
    ) async {
      await tester.pumpWidget(
        cardPage(
          _card(
            selected: true,
            extra: const SizedBox(key: ValueKey('extra'), height: 30),
          ),
        ),
      );

      final line = tester.getRect(find.text(_description));
      final extra = tester.getRect(find.byKey(const ValueKey('extra')));
      expect(extra.top - line.bottom, 12);
      expect(extra.left, 14);
      expect(extra.width, 350 - 28);
      expect(
        tester.getRect(find.byType(RoomRuleCard)).bottom - extra.bottom,
        14,
      );
    });

    testWidgets('is not drawn when the rule is not chosen', (tester) async {
      await tester.pumpWidget(
        cardPage(
          _card(extra: const SizedBox(key: ValueKey('extra'), height: 30)),
        ),
      );

      expect(find.byKey(const ValueKey('extra')), findsNothing);
    });

    testWidgets('a chosen rule with no extra box is as high as the other', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_card(selected: true)));
      final chosen = tester.getSize(find.byType(RoomRuleCard)).height;
      await tester.pumpWidget(cardPage(_card()));

      expect(tester.getSize(find.byType(RoomRuleCard)).height, chosen);
    });
  });

  group('what the user can do', () {
    testWidgets('a tap on the name, the line or the radio calls onTap', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(cardPage(_card(onTap: () => taps++)));

      await tester.tap(find.text('Everyone in Room'));
      await tester.tap(find.text(_description));
      await tester.tap(find.byType(RoomRadio));

      expect(taps, 3);
    });

    testWidgets('a tap on the extra box does not call onTap', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        cardPage(
          _card(
            selected: true,
            onTap: () => taps++,
            extra: const SizedBox(key: ValueKey('extra'), height: 30),
          ),
        ),
      );

      await tester.tap(find.byKey(const ValueKey('extra')));

      expect(taps, 0);
    });

    testWidgets('a screen reader hears a radio button of a group, with its '
        'state, its small word and its line', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(cardPage(_card(selected: true)));

      final node = tester.getSemantics(
        find.bySemanticsLabel('Everyone in Room, Open'),
      );
      expect(node.flagsCollection.isChecked, CheckedState.isTrue);
      expect(node.flagsCollection.isInMutuallyExclusiveGroup, isTrue);
      expect(node.hint, _description);
      handle.dispose();
    });

    testWidgets('a rule that is not chosen says it is not checked', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(cardPage(_card()));

      final node = tester.getSemantics(
        find.bySemanticsLabel('Everyone in Room, Open'),
      );
      expect(node.flagsCollection.isChecked, CheckedState.isFalse);
      handle.dispose();
    });

    testWidgets('with no small word the label is only the name', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(cardPage(_card(tag: null)));

      expect(find.bySemanticsLabel('Everyone in Room'), findsOneWidget);
      handle.dispose();
    });
  });

  group('the details', () {
    testWidgets(
      'a screen reader hears the radio button as one node: the name and '
      'the line are not read a second time',
      (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(cardPage(_card(selected: true)));

        // The label is the name and the small word, and nothing more: the texts
        // inside are not added to it.
        final node = tester.getSemantics(
          find.bySemanticsLabel('Everyone in Room, Open'),
        );
        expect(node.label, 'Everyone in Room, Open');
        expect(find.bySemanticsLabel('Everyone in Room'), findsNothing);
        expect(find.bySemanticsLabel('Open'), findsNothing);
        expect(find.bySemanticsLabel(_description), findsNothing);
        handle.dispose();
      },
    );

    testWidgets('in a card that is too narrow the name keeps 8 pixels from the '
        'small word', (tester) async {
      await tester.pumpWidget(
        cardPage(
          Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 150,
              child: RoomRuleCard(
                title: 'Everyone in Room and more',
                tag: 'Open',
                description: 'x',
                selected: false,
                onTap: () {},
              ),
            ),
          ),
        ),
      );

      expect(
        tester.getRect(find.text('Open')).left -
            tester.getRect(find.textContaining('Everyone')).right,
        8,
      );
    });
  });
}
