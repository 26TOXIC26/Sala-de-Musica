import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/features/events/room_time_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// One tile of the time of the event (mini phase 4.7). The numbers come from the Figma
// frame "Music Room — Create Room" (`1:1098`), tiles `1:1192` and `1:1201`: 169 x 68,
// 12 inside, a label of 16, 4, the hour of 24 and the pill of 20.

Widget _tile({
  String label = 'Starts',
  String time = '8:00 PM',
  String? day = 'Tonight',
  bool accent = true,
}) {
  return Align(
    alignment: Alignment.topLeft,
    child: SizedBox(
      width: 169,
      child: RoomTimeTile(
        label: label,
        time: time,
        day: day,
        dayIsAccent: accent,
      ),
    ),
  );
}

/// The pill around the day.
Finder _pill(String day) => find
    .ancestor(of: find.text(day), matching: find.byType(DecoratedBox))
    .first;

void main() {
  setUpAll(loadAppFonts);

  testWidgets('is 169 x 68: the text-field color and corners of 12', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(_tile()));

    expect(
      tester.getRect(find.byType(RoomTimeTile)),
      const Rect.fromLTWH(0, 0, 169, 68),
    );
    final box = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byType(RoomTimeTile),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    final decoration = box.decoration as BoxDecoration;
    expect(decoration.color, AppColors.surfaceTextField);
    expect(decoration.borderRadius, BorderRadius.circular(12));
  });

  testWidgets('the label is 12 from the top and the left, 16 high: Inter '
      'Medium 12, tracking 0.24, soft', (tester) async {
    await tester.pumpWidget(cardPage(_tile()));

    final rect = tester.getRect(find.text('Starts'));
    expect(rect.left, 12);
    expect(rect.top, 12);
    expect(rect.height, 16);
    final style = tester.widget<Text>(find.text('Starts')).style!;
    expect(style.fontFamily, AppText.bodyFont);
    expect(style.fontWeight, FontWeight.w500);
    expect(style.fontSize, 12);
    expect(style.height, closeTo(16 / 12, 0.001));
    expect(style.letterSpacing, 0.24);
    expect(style.color, AppColors.textSoft);
  });

  testWidgets('the hour is 4 under the label, 24 high: Plus Jakarta SemiBold '
      '18, tracking -0.09', (tester) async {
    await tester.pumpWidget(cardPage(_tile()));

    final rect = tester.getRect(find.text('8:00 PM'));
    expect(rect.left, 12);
    expect(rect.top, 32);
    expect(rect.height, 24);
    final style = tester.widget<Text>(find.text('8:00 PM')).style!;
    expect(style.fontFamily, AppText.titleFont);
    expect(style.fontWeight, FontWeight.w600);
    expect(style.fontSize, 18);
    expect(style.height, closeTo(24 / 18, 0.001));
    expect(style.letterSpacing, -0.09);
    expect(style.color, AppColors.textPrimary);
  });

  testWidgets('the pill is on the right, 20 high, in the middle of the hour: '
      '8 on the sides, 2 above and under', (tester) async {
    await tester.pumpWidget(cardPage(_tile()));

    final pill = tester.getRect(_pill('Tonight'));
    expect(pill.right, 169 - 12);
    expect(pill.height, 20);
    expect(pill.center.dy, 44);
    final word = tester.getRect(find.text('Tonight'));
    expect(word.left - pill.left, 8);
    expect(pill.right - word.right, 8);
    expect(word.height, 16);
    final decoration =
        tester.widget<DecoratedBox>(_pill('Tonight')).decoration
            as BoxDecoration;
    expect(decoration.borderRadius, BorderRadius.circular(999));
  });

  testWidgets('an accent pill is cyan on a teal tint', (tester) async {
    await tester.pumpWidget(cardPage(_tile()));

    final decoration =
        tester.widget<DecoratedBox>(_pill('Tonight')).decoration
            as BoxDecoration;
    expect(decoration.color, AppColors.surfaceTealTint);
    final style = tester.widget<Text>(find.text('Tonight')).style!;
    expect(style.color, AppColors.actionPrimary);
    expect(style.fontWeight, FontWeight.w500);
    expect(style.fontSize, 12);
    expect(style.height, closeTo(16 / 12, 0.001));
    expect(style.letterSpacing, 0.24);
  });

  testWidgets('a pill that is not an accent is muted on the chip color', (
    tester,
  ) async {
    await tester.pumpWidget(
      cardPage(
        _tile(label: 'Closes', time: '1:00 AM', day: '+1 Day', accent: false),
      ),
    );

    final decoration =
        tester.widget<DecoratedBox>(_pill('+1 Day')).decoration
            as BoxDecoration;
    expect(decoration.color, AppColors.surfaceChip);
    expect(
      tester.widget<Text>(find.text('+1 Day')).style!.color,
      AppColors.textMuted,
    );
  });

  testWidgets('with no day there is no pill, and the tile is as high', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(_tile(day: null)));

    expect(find.text('Tonight'), findsNothing);
    expect(tester.getSize(find.byType(RoomTimeTile)).height, 68);
    expect(tester.getRect(find.text('8:00 PM')).top, 32);
  });

  testWidgets('a screen reader says one sentence: Starts, 8:00 PM, Tonight', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(cardPage(_tile()));

    expect(find.bySemanticsLabel('Starts, 8:00 PM, Tonight'), findsOneWidget);
    expect(find.bySemanticsLabel('8:00 PM'), findsNothing);
    handle.dispose();
  });

  testWidgets('with no day the sentence has only the label and the hour', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      cardPage(_tile(label: 'Closes', time: '3:00 PM', day: null)),
    );

    expect(find.bySemanticsLabel('Closes, 3:00 PM'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('a long day does not break the tile', (tester) async {
    await tester.pumpWidget(
      cardPage(_tile(time: '12:30 PM', day: '+10 Days', accent: false)),
    );

    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(RoomTimeTile)).height, 68);
  });

  testWidgets('a pill that is not told to be an accent is muted', (
    tester,
  ) async {
    await tester.pumpWidget(
      cardPage(
        const Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 169,
            child: RoomTimeTile(
              label: 'Closes',
              time: '1:00 AM',
              day: '+1 Day',
            ),
          ),
        ),
      ),
    );

    final decoration =
        tester.widget<DecoratedBox>(_pill('+1 Day')).decoration
            as BoxDecoration;
    expect(decoration.color, AppColors.surfaceChip);
  });

  testWidgets(
    'in a tile that is too narrow the hour is cut with three dots and '
    'keeps 8 pixels from the pill',
    (tester) async {
      await tester.pumpWidget(
        cardPage(
          const Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 120,
              child: RoomTimeTile(
                label: 'Starts',
                time: '12:30 PM',
                day: '+10 Days',
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      final time = tester.widget<Text>(find.text('12:30 PM'));
      expect(time.maxLines, 1);
      expect(time.overflow, TextOverflow.ellipsis);
      expect(
        tester.getRect(_pill('+10 Days')).left -
            tester.getRect(find.text('12:30 PM')).right,
        8,
      );
    },
  );

  group('a tile that can be tapped (4.10)', () {
    Widget tappable({VoidCallback? onTap, bool problem = false}) {
      return Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 169,
          child: RoomTimeTile(
            label: 'Closes',
            time: '1:00 AM',
            day: '+1 Day',
            onTap: onTap,
            hasProblem: problem,
          ),
        ),
      );
    }

    testWidgets('a tap anywhere on the tile calls onTap', (tester) async {
      var taps = 0;
      await tester.pumpWidget(cardPage(tappable(onTap: () => taps++)));

      await tester.tap(find.text('Closes'));
      await tester.tap(find.text('1:00 AM'));
      await tester.tap(find.text('+1 Day'));

      expect(taps, 3);
    });

    testWidgets('the wave of the tap has the corners of the tile (12)', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(tappable(onTap: () {})));

      expect(
        tester.widget<InkWell>(find.byType(InkWell)).borderRadius,
        BorderRadius.circular(12),
      );
      expect(
        tester.getRect(find.byType(InkWell)),
        const Rect.fromLTWH(0, 0, 169, 68),
      );
    });

    testWidgets('a tile with no onTap has no wave and is not a button', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(cardPage(tappable()));

      expect(find.byType(InkWell), findsNothing);
      final node = tester.getSemantics(
        find.bySemanticsLabel('Closes, 1:00 AM, +1 Day'),
      );
      expect(node.flagsCollection.isButton, isFalse);
      handle.dispose();
    });

    testWidgets('a tile with onTap is a button for a screen reader, with the '
        'same sentence', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(cardPage(tappable(onTap: () {})));

      final node = tester.getSemantics(
        find.bySemanticsLabel('Closes, 1:00 AM, +1 Day'),
      );
      expect(node.flagsCollection.isButton, isTrue);
      handle.dispose();
    });

    testWidgets('a problem: a line of 1.5 in the error color inside the edge', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(tappable(problem: true)));

      final box = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(RoomTimeTile),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final border = (box.decoration as BoxDecoration).border! as Border;
      expect(border.top.color, AppColors.textError);
      expect(border.top.width, 1.5);
      expect(border.top.strokeAlign, BorderSide.strokeAlignInside);
    });

    testWidgets('no problem: no line, and the tile is still 68 high', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(tappable()));

      final box = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(RoomTimeTile),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect((box.decoration as BoxDecoration).border, isNull);
      expect(tester.getSize(find.byType(RoomTimeTile)).height, 68);
    });
  });
}
