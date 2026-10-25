import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/features/events/room_radius_box.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The box of the rule *Location + Time Restricted* (mini phase 4.9). The numbers come
// from the Figma frame "Music Room — Create Room" (`1:1098`), box `1:1301`: the page
// color, corners of 12, 12 inside; the bar is 298 wide, and 50 meters fill 119.19 of it.

/// The box in a column of 322 (a card of 350 with 14 inside).
Widget _box({
  double meters = 50,
  String window = '8:00 PM – 1:00 AM',
  ValueChanged<double>? onChanged,
}) {
  return Align(
    alignment: Alignment.topLeft,
    child: SizedBox(
      width: 322,
      child: RoomRadiusBox(
        meters: meters,
        window: window,
        onChanged: onChanged ?? (_) {},
      ),
    ),
  );
}

/// The track of the bar (8 high), and the green part in it.
Finder _track() {
  return find.byWidgetPredicate(
    (widget) =>
        widget is DecoratedBox &&
        widget.decoration is BoxDecoration &&
        (widget.decoration as BoxDecoration).color ==
            AppColors.surfaceTextField &&
        (widget.decoration as BoxDecoration).borderRadius ==
            BorderRadius.circular(999),
  );
}

Finder _fill() {
  return find.byWidgetPredicate(
    (widget) =>
        widget is DecoratedBox &&
        widget.decoration is BoxDecoration &&
        (widget.decoration as BoxDecoration).color == AppColors.statusSuccess &&
        (widget.decoration as BoxDecoration).borderRadius ==
            BorderRadius.circular(999),
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('the numbers of the bar', () {
    test('goes from 10 to 110 meters in steps of 10', () {
      expect(RoomRadiusBox.minMeters, 10);
      expect(RoomRadiusBox.maxMeters, 110);
      expect(RoomRadiusBox.stepMeters, 10);
    });

    test('50 meters fill 40 percent of the bar, like Figma', () {
      const box = RoomRadiusBox(meters: 50, window: '', onChanged: _ignore);

      expect(box.fraction, closeTo(0.4, 0.0001));
    });

    test('the smallest radius is an empty bar, the biggest is a full one', () {
      expect(
        const RoomRadiusBox(
          meters: 10,
          window: '',
          onChanged: _ignore,
        ).fraction,
        0,
      );
      expect(
        const RoomRadiusBox(
          meters: 110,
          window: '',
          onChanged: _ignore,
        ).fraction,
        1,
      );
    });

    test('a radius outside the bar is cut to it', () {
      expect(
        const RoomRadiusBox(meters: 0, window: '', onChanged: _ignore).fraction,
        0,
      );
      expect(
        const RoomRadiusBox(
          meters: 500,
          window: '',
          onChanged: _ignore,
        ).fraction,
        1,
      );
    });

    test('a place on the bar gives a radius in steps of 10', () {
      expect(RoomRadiusBox.metersFor(0), 10);
      expect(RoomRadiusBox.metersFor(1), 110);
      expect(RoomRadiusBox.metersFor(0.4), 50);
      expect(RoomRadiusBox.metersFor(0.5), 60);
      expect(RoomRadiusBox.metersFor(0.43), 50);
      expect(RoomRadiusBox.metersFor(0.46), 60);
      expect(RoomRadiusBox.metersFor(0.04), 10);
      expect(RoomRadiusBox.metersFor(0.06), 20);
    });

    test('a place outside the bar is cut to its ends', () {
      expect(RoomRadiusBox.metersFor(-3), 10);
      expect(RoomRadiusBox.metersFor(7), 110);
    });
  });

  group('the look', () {
    testWidgets('the box has the page color, corners of 12 and 12 inside', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_box()));

      final box = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(RoomRadiusBox),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final decoration = box.decoration as BoxDecoration;
      expect(decoration.color, AppColors.backgroundPage);
      expect(decoration.borderRadius, BorderRadius.circular(12));
      expect(tester.getRect(find.text('Voting radius')).top, 12);
    });

    testWidgets(
      'the first line: a green radar of 15, 8, "Voting radius" and the '
      'number on the right',
      (tester) async {
        await tester.pumpWidget(cardPage(_box()));

        final radar = iconNamed('radar_15.svg');
        expect(tester.getRect(radar).left, 12);
        expectSize(tester, radar, 15, 14.325);
        expect(
          iconColor(tester, 'radar_15.svg'),
          const ColorFilter.mode(AppColors.statusSuccess, BlendMode.srcIn),
        );
        final label = tester.getRect(find.text('Voting radius'));
        expect(label.left, closeTo(12 + 15 + 8, 0.001));
        expect(label.height, 16);
        final style = tester.widget<Text>(find.text('Voting radius')).style!;
        expect(style.fontWeight, FontWeight.w500);
        expect(style.fontSize, 12);
        expect(style.height, closeTo(16 / 12, 0.001));
        expect(style.letterSpacing, 0.24);
        expect(style.color, AppColors.textPrimary);

        final number = tester.getRect(find.text('50 meters'));
        expect(number.right, 322 - 12);
        expect(number.height, 16);
        final numberStyle = tester.widget<Text>(find.text('50 meters')).style!;
        expect(numberStyle.fontFamily, AppText.bodyFont);
        expect(numberStyle.fontWeight, FontWeight.w600);
        expect(numberStyle.fontSize, 14);
        expect(numberStyle.height, closeTo(16 / 14, 0.001));
        expect(numberStyle.letterSpacing, 0.28);
        expect(numberStyle.color, AppColors.statusSuccess);
      },
    );

    testWidgets('the words of Figma about hardware are not there', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_box()));

      expect(find.textContaining('Proximity'), findsNothing);
      expect(find.textContaining('Rig'), findsNothing);
    });

    testWidgets('the bar is 298 wide and 8 high, 10 under the first line', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_box()));

      expect(
        tester.getRect(_track()),
        const Rect.fromLTWH(12, 12 + 16 + 10, 298, 8),
      );
      final decoration =
          tester.widget<DecoratedBox>(_track()).decoration as BoxDecoration;
      expect(decoration.color, AppColors.surfaceTextField);
    });

    testWidgets('50 meters: the green part is 119.2 wide, from the left, fully '
        'round', (tester) async {
      await tester.pumpWidget(cardPage(_box()));

      final fill = tester.getRect(_fill());
      expect(fill.left, 12);
      expect(fill.width, closeTo(119.2, 0.01));
      expect(fill.height, 8);
    });

    testWidgets('other radii: 10 meters is nothing, 110 is the whole bar', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_box(meters: 110)));
      expect(tester.getSize(_fill()).width, 298);
      expect(find.text('110 meters'), findsOneWidget);

      await tester.pumpWidget(cardPage(_box(meters: 10)));
      expect(tester.getSize(_fill()).width, 0);
      expect(find.text('10 meters'), findsOneWidget);
    });

    testWidgets('the window: "Active Window" on the left, the hours on the '
        'right, 10 + 4 under the bar', (tester) async {
      await tester.pumpWidget(cardPage(_box()));

      final label = tester.getRect(find.text('Active Window'));
      expect(label.left, 12);
      // 12 + 16 + 10 + 8 + 10 + 4.
      expect(label.top, 60);
      expect(label.height, 18);
      final style = tester.widget<Text>(find.text('Active Window')).style!;
      expect(style.fontWeight, FontWeight.w400);
      expect(style.fontSize, 12);
      expect(style.height, closeTo(18 / 12, 0.001));
      expect(style.letterSpacing, 0.12);
      expect(style.color, AppColors.textSoft);

      final hours = tester.getRect(find.text('8:00 PM – 1:00 AM'));
      expect(hours.right, 322 - 12);
      expect(hours.height, 16);
      expect(hours.top, 61);
      final hoursStyle = tester
          .widget<Text>(find.text('8:00 PM – 1:00 AM'))
          .style!;
      expect(hoursStyle.fontWeight, FontWeight.w600);
      expect(hoursStyle.fontSize, 14);
      expect(hoursStyle.height, closeTo(16 / 14, 0.001));
      expect(hoursStyle.letterSpacing, 0.28);
      expect(hoursStyle.color, AppColors.textPrimary);
    });

    testWidgets(
      'the note: the text-field color, corners of 8, 8 inside, an info '
      'icon, then the sentence on lines of 15',
      (tester) async {
        await tester.pumpWidget(cardPage(_box()));

        final icon = iconNamed('info_15.svg');
        expectSize(tester, icon, 13.3333, 15.3333);
        expect(
          iconColor(tester, 'info_15.svg'),
          const ColorFilter.mode(AppColors.textWarning, BlendMode.srcIn),
        );
        final note = find
            .ancestor(of: icon, matching: find.byType(DecoratedBox))
            .first;
        final decoration =
            tester.widget<DecoratedBox>(note).decoration as BoxDecoration;
        expect(decoration.color, AppColors.surfaceTextField);
        expect(decoration.borderRadius, BorderRadius.circular(8));
        final rect = tester.getRect(note);
        expect(rect.left, 12);
        expect(rect.width, 298);
        // 10 under the line of the window.
        expect(rect.top, 60 + 18 + 10);
        final text = tester.getRect(find.textContaining('Listeners outside'));
        expect(text.left - tester.getRect(icon).right, closeTo(8, 0.01));
        expect(text.top, rect.top + 8);
        final style = tester
            .widget<Text>(find.textContaining('Listeners outside'))
            .style!;
        expect(style.fontSize, 12);
        expect(style.height, closeTo(15 / 12, 0.001));
        expect(style.letterSpacing, 0.12);
        expect(style.color, AppColors.textSoft);
        // Three lines of 15, 8 above and under.
        expect(text.height, 45);
        expect(rect.height, 45 + 16);
      },
    );

    testWidgets('the box is 12 + 16 + 10 + 8 + 10 + 22 + 10 + 61 + 12 high', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_box()));

      expect(tester.getSize(find.byType(RoomRadiusBox)).height, 161);
    });
  });

  group('the user moves the bar', () {
    testWidgets(
      'a tap in the middle of the bar gives the radius of the middle: '
      '60 meters',
      (tester) async {
        final seen = <double>[];
        await tester.pumpWidget(cardPage(_box(onChanged: seen.add)));

        await tester.tapAt(tester.getTopLeft(_track()) + const Offset(149, 4));

        expect(seen, [60]);
      },
    );

    testWidgets('a tap at the left end gives 10, at the right end 110', (
      tester,
    ) async {
      final seen = <double>[];
      await tester.pumpWidget(cardPage(_box(onChanged: seen.add)));
      final left = tester.getTopLeft(_track());

      await tester.tapAt(left + const Offset(1, 4));
      await tester.tapAt(left + const Offset(297, 4));

      expect(seen, [10, 110]);
    });

    testWidgets('a drag to the right gives bigger radii, step by step', (
      tester,
    ) async {
      final seen = <double>[];
      await tester.pumpWidget(cardPage(_box(meters: 10, onChanged: seen.add)));
      final start = tester.getTopLeft(_track()) + const Offset(2, 4);

      final gesture = await tester.startGesture(start);
      await gesture.moveBy(const Offset(60, 0));
      await gesture.moveBy(const Offset(60, 0));
      await gesture.moveBy(const Offset(60, 0));
      await gesture.up();

      expect(seen, isNotEmpty);
      expect(seen.last, greaterThan(seen.first));
      expect(seen.every((value) => value % 10 == 0), isTrue);
      expect(seen.every((value) => value >= 10 && value <= 110), isTrue);
    });

    testWidgets('a drag past the ends stays between 10 and 110', (
      tester,
    ) async {
      final seen = <double>[];
      await tester.pumpWidget(cardPage(_box(onChanged: seen.add)));
      final start = tester.getTopLeft(_track()) + const Offset(150, 4);

      final gesture = await tester.startGesture(start);
      for (var i = 0; i < 8; i++) {
        await gesture.moveBy(const Offset(100, 0));
      }
      for (var i = 0; i < 16; i++) {
        await gesture.moveBy(const Offset(-100, 0));
      }
      await gesture.up();

      expect(seen.every((value) => value >= 10 && value <= 110), isTrue);
      expect(seen, contains(110));
      expect(seen, contains(10));
    });

    testWidgets(
      'a tap a little over or under the bar (the place that takes the '
      'touch is the bar)',
      (tester) async {
        final seen = <double>[];
        await tester.pumpWidget(cardPage(_box(onChanged: seen.add)));

        // Over the bar is the first line: nothing moves there.
        await tester.tapAt(
          tester.getTopLeft(_track()) + const Offset(100, -12),
        );

        expect(seen, isEmpty);
      },
    );
  });

  group('a screen reader', () {
    testWidgets('hears a slider with its value in meters', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(cardPage(_box()));

      final node = tester.getSemantics(
        find.bySemanticsLabel('Voting radius').last,
      );
      expect(node.flagsCollection.isSlider, isTrue);
      expect(node.value, '50 meters');
      expect(node.increasedValue, '60 meters');
      expect(node.decreasedValue, '40 meters');
      handle.dispose();
    });

    testWidgets('can raise and lower the radius by 10', (tester) async {
      final handle = tester.ensureSemantics();
      final seen = <double>[];
      await tester.pumpWidget(cardPage(_box(onChanged: seen.add)));
      tester.semantics.performAction(
        find.semantics.byAction(SemanticsAction.increase),
        SemanticsAction.increase,
      );
      tester.semantics.performAction(
        find.semantics.byAction(SemanticsAction.decrease),
        SemanticsAction.decrease,
      );

      expect(seen, [60, 40]);
      handle.dispose();
    });

    testWidgets('at the biggest radius it cannot be raised, at the smallest it '
        'cannot be lowered', (tester) async {
      final handle = tester.ensureSemantics();
      final seen = <double>[];
      await tester.pumpWidget(cardPage(_box(meters: 110, onChanged: seen.add)));
      tester.semantics.performAction(
        find.semantics.byAction(SemanticsAction.increase),
        SemanticsAction.increase,
      );
      expect(seen, isEmpty);

      await tester.pumpWidget(cardPage(_box(meters: 10, onChanged: seen.add)));
      tester.semantics.performAction(
        find.semantics.byAction(SemanticsAction.decrease),
        SemanticsAction.decrease,
      );
      expect(seen, isEmpty);
      handle.dispose();
    });

    testWidgets('the values at the ends do not go outside the bar', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(cardPage(_box(meters: 110)));

      final node = tester.getSemantics(
        find.bySemanticsLabel('Voting radius').last,
      );
      expect(node.increasedValue, '110 meters');
      expect(node.decreasedValue, '100 meters');
      handle.dispose();
    });
  });

  group('the details', () {
    testWidgets('the note says the whole sentence', (tester) async {
      await tester.pumpWidget(cardPage(_box()));

      expect(
        find.text(
          'Listeners outside this area can tune into the live broadcast but '
          'cannot cast democratic votes on upcoming tracks.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('in a box that is too narrow the label keeps 8 pixels from the '
        'number, and the window keeps 8 from "Active Window"', (tester) async {
      await tester.pumpWidget(
        cardPage(
          Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 190,
              child: RoomRadiusBox(
                meters: 110,
                window: '11:30 PM – 12:30 AM',
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(
        tester.getRect(find.text('110 meters')).left -
            tester.getRect(find.text('Voting radius')).right,
        8,
      );
      expect(
        tester.getRect(find.text('11:30 PM – 12:30 AM')).left -
            tester.getRect(find.text('Active Window')).right,
        8,
      );
    });
  });
}

void _ignore(double _) {}
