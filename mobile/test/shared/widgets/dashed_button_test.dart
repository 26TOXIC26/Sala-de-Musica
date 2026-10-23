import 'dart:ui' as ui;

import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/dashed_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The numbers come from the frame "Add genre" of the Edit profile page of Figma
// (`17:48943`): 318 x 38, a line of 1 pixel inside the edge, dashes of 4 with 4
// between them, a fully round pill, the text in cyan (Inter Medium 12).

Widget _page(Widget child, {double width = 318}) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: width, child: child),
      ),
    ),
  );
}

/// The painter that draws the dashes.
DashedPillPainter _painter(WidgetTester tester) {
  return tester
          .widget<CustomPaint>(
            find.descendant(
              of: find.byType(DashedButton),
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is CustomPaint &&
                    widget.foregroundPainter is DashedPillPainter,
              ),
            ),
          )
          .foregroundPainter!
      as DashedPillPainter;
}

/// Draws [painter] on a picture of [size] and gives the pixels (red, green,
/// blue, alpha; one row after the other).
Future<List<int>> _pixels(
  WidgetTester tester,
  DashedPillPainter painter,
  Size size,
) async {
  final recorder = ui.PictureRecorder();
  painter.paint(Canvas(recorder), size);
  final picture = recorder.endRecording();
  return (await tester.runAsync(() async {
    final image = await picture.toImage(
      size.width.toInt(),
      size.height.toInt(),
    );
    final data = await image.toByteData();
    return data!.buffer.asUint8List().toList();
  }))!;
}

void main() {
  setUpAll(loadAppFonts);

  group('the button', () {
    testWidgets('is 38 high and as wide as the space it has', (tester) async {
      await tester.pumpWidget(
        _page(DashedButton(label: '+ Add genre', onPressed: () {})),
      );

      expect(tester.getSize(find.byType(DashedButton)), const Size(318, 38));
      await tester.pumpWidget(
        _page(DashedButton(label: '+ Add genre', onPressed: () {}), width: 200),
      );
      expect(tester.getSize(find.byType(DashedButton)), const Size(200, 38));
    });

    testWidgets('the text is in the middle: cyan, Inter Medium 12 with a line '
        'of 15', (tester) async {
      await tester.pumpWidget(
        _page(DashedButton(label: '+ Add genre', onPressed: () {})),
      );

      final text = tester.getRect(find.text('+ Add genre'));
      expect(text.center.dx, closeTo(159, 0.6));
      expect(text.center.dy, closeTo(19, 0.6));
      final style = tester.widget<Text>(find.text('+ Add genre')).style!;
      expect(style.fontFamily, AppText.bodyFont);
      expect(style.fontSize, 12);
      expect(style.fontWeight, FontWeight.w500);
      expect(style.height, closeTo(15 / 12, 0.001));
      expect(style.color, AppColors.accentCyan);
    });

    testWidgets('a tap calls onPressed (anywhere on the pill)', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _page(DashedButton(label: '+ Add genre', onPressed: () => taps++)),
      );

      await tester.tap(find.text('+ Add genre'));
      expect(taps, 1);
      await tester.tapAt(const Offset(60, 19));
      expect(taps, 2);
    });

    testWidgets('without onPressed it is pale (40%) and does nothing', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(const DashedButton(label: '+ Add genre', onPressed: null)),
      );

      final opacity = tester.widget<Opacity>(
        find.descendant(
          of: find.byType(DashedButton),
          matching: find.byType(Opacity),
        ),
      );
      expect(opacity.opacity, 0.4);
      expect(tester.widget<InkWell>(find.byType(InkWell)).onTap, isNull);
    });

    testWidgets('an active button is not pale', (tester) async {
      await tester.pumpWidget(
        _page(DashedButton(label: '+ Add genre', onPressed: () {})),
      );

      expect(
        tester
            .widget<Opacity>(
              find.descendant(
                of: find.byType(DashedButton),
                matching: find.byType(Opacity),
              ),
            )
            .opacity,
        1,
      );
    });

    testWidgets('a screen reader finds a button with the text', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _page(DashedButton(label: '+ Add genre', onPressed: () {})),
      );

      expect(find.bySemanticsLabel('+ Add genre'), findsOneWidget);
      handle.dispose();
    });
  });

  group('the line', () {
    testWidgets('is the soft color, 1 pixel, with dashes of 4 and 4 between', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(DashedButton(label: '+ Add genre', onPressed: () {})),
      );

      final painter = _painter(tester);
      expect(painter.color, AppColors.textSoft);
      expect(painter.strokeWidth, 1);
      expect(painter.dash, 4);
      expect(painter.gap, 4);
    });

    testWidgets('on the picture: dashes of 4 then holes of 4 along the top '
        'edge, inside the box', (tester) async {
      const painter = DashedPillPainter(color: AppColors.textSoft);
      const size = Size(318, 38);
      final pixels = await _pixels(tester, painter, size);

      int alpha(int x, int y) => pixels[(y * 318 + x) * 4 + 3];
      // The top edge is a straight line from x = 19.5 to x = 298.5. The path
      // starts at the right end of the top edge (the path of a round box starts
      // at the right), so we look for the pattern itself: along y = 0 there are
      // dashes and holes, and every dash is about 4 long.
      final onTop = [for (var x = 30; x < 290; x++) alpha(x, 0) > 100];
      expect(onTop.where((on) => on).length, greaterThan(60));
      expect(onTop.where((on) => !on).length, greaterThan(60));
      // The runs: no run of "on" is longer than 5 pixels, none of "off" longer
      // than 5 (the dashes are 4, and a pixel can get a little color).
      var longest = 0;
      var run = 0;
      bool? last;
      for (final on in onTop) {
        if (on == last) {
          run++;
        } else {
          run = 1;
          last = on;
        }
        if (run > longest) longest = run;
      }
      expect(longest, lessThanOrEqualTo(5));
      // The line is not cut at the left end of the pill: at its tip (the first
      // 2 columns, a little above and under the middle) there is color.
      expect(
        [
          for (var x = 0; x < 2; x++)
            for (var y = 10; y < 28; y++) alpha(x, y),
        ].any((value) => value > 0),
        isTrue,
      );
    });

    test('the dashes close evenly around the pill: all dashes and all holes '
        'are about 4, also the hole where the two ends of the line meet', () {
      // The line of the 318 x 38 pill, in the middle of the 1 pixel line: about
      // 676 long (2 x 280 of straight line and a circle of 37 wide).
      final path = Path()
        ..addRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(0.5, 0.5, 317, 37),
            const Radius.circular(18.5),
          ),
        );
      final length = path.computeMetrics().single.length;
      expect(length, closeTo(676, 2));

      final dashes = DashedPillPainter.dashesOn(length, dash: 4, gap: 4);

      expect(dashes.length, inInclusiveRange(84, 85));
      for (final (start, end) in dashes) {
        expect(end - start, closeTo(4, 0.1));
      }
      // The holes between the dashes, and the hole at the end of the line.
      for (var i = 1; i < dashes.length; i++) {
        expect(dashes[i].$1 - dashes[i - 1].$2, closeTo(4, 0.1), reason: '$i');
      }
      expect(dashes.first.$1, 0);
      expect(length - dashes.last.$2, closeTo(4, 0.1));
    });

    test('a line that is too short for 2 dashes still has one', () {
      expect(DashedPillPainter.dashesOn(3, dash: 4, gap: 4), hasLength(1));
      expect(DashedPillPainter.dashesOn(0, dash: 4, gap: 4), hasLength(1));
      // 12 long: 1 dash and 1 hole, then...  1.5 periods round to 2.
      expect(DashedPillPainter.dashesOn(12, dash: 4, gap: 4), hasLength(2));
    });

    test('other dashes and holes: 6 and 2 on a line of 80 give 10 dashes', () {
      final dashes = DashedPillPainter.dashesOn(80, dash: 6, gap: 2);

      expect(dashes, hasLength(10));
      expect(dashes.first, (0.0, 6.0));
      expect(dashes.last.$2, closeTo(80 - 2, 0.001));
    });

    testWidgets('one long dash (a solid line) follows a fully round pill, '
        'inside the box: the corners are empty', (tester) async {
      const painter = DashedPillPainter(
        color: AppColors.textSoft,
        dash: 1000,
        gap: 0,
      );
      final pixels = await _pixels(tester, painter, const Size(318, 38));

      int alpha(int x, int y) => pixels[(y * 318 + x) * 4 + 3];
      int around(int x, int y) {
        return [
          for (var dx = -1; dx <= 1; dx++)
            for (var dy = -1; dy <= 1; dy++) alpha(x + dx, y + dy),
        ].reduce((a, b) => a > b ? a : b);
      }

      // The 4 middle points of the sides have the full color: the line is 1
      // pixel, and all of it is inside the box (not half of it outside).
      expect(alpha(159, 0), greaterThan(230), reason: 'top');
      expect(alpha(159, 37), greaterThan(230), reason: 'bottom');
      expect(alpha(0, 19), greaterThan(230), reason: 'left tip');
      expect(alpha(317, 19), greaterThan(230), reason: 'right tip');
      // The corners are empty (the ends are half circles, not corners)...
      expect(alpha(0, 0), 0);
      expect(alpha(1, 1), 0);
      expect(alpha(316, 1), 0);
      expect(alpha(1, 36), 0);
      expect(alpha(316, 36), 0);
      // ...and the line goes round them, at 45 degrees of a circle of 18.5.
      expect(around(6, 6), greaterThan(150), reason: 'top left');
      expect(around(311, 6), greaterThan(150), reason: 'top right');
      expect(around(6, 31), greaterThan(150), reason: 'bottom left');
      expect(around(311, 31), greaterThan(150), reason: 'bottom right');
    });

    testWidgets('the button has no background of its own (the card shows '
        'through)', (tester) async {
      await tester.pumpWidget(
        _page(DashedButton(label: '+ Add genre', onPressed: () {})),
      );

      final material = tester.widget<Material>(
        find.descendant(
          of: find.byType(DashedButton),
          matching: find.byType(Material),
        ),
      );
      expect(material.type, MaterialType.transparency);
    });

    testWidgets('a line of another color is drawn in that color', (
      tester,
    ) async {
      const painter = DashedPillPainter(color: AppColors.accentCyan);
      final pixels = await _pixels(tester, painter, const Size(100, 38));

      // Find a pixel that has color, and check that it is cyan (the picture
      // keeps the colors multiplied by the opacity, so we divide by it).
      var found = false;
      for (var i = 0; i < pixels.length; i += 4) {
        final alpha = pixels[i + 3];
        if (alpha > 200) {
          expect(pixels[i] * 255 / alpha, closeTo(0x5F, 3));
          expect(pixels[i + 1] * 255 / alpha, closeTo(0xA8, 3));
          expect(pixels[i + 2] * 255 / alpha, closeTo(0xB3, 3));
          found = true;
          break;
        }
      }
      expect(found, isTrue);
    });

    test('draws again when the color, the thickness or the dashes change', () {
      const base = DashedPillPainter(color: AppColors.textSoft);
      expect(base.shouldRepaint(base), isFalse);
      expect(
        base.shouldRepaint(
          const DashedPillPainter(color: AppColors.accentCyan),
        ),
        isTrue,
      );
      expect(
        base.shouldRepaint(
          const DashedPillPainter(color: AppColors.textSoft, strokeWidth: 2),
        ),
        isTrue,
      );
      expect(
        base.shouldRepaint(
          const DashedPillPainter(color: AppColors.textSoft, dash: 6),
        ),
        isTrue,
      );
      expect(
        base.shouldRepaint(
          const DashedPillPainter(color: AppColors.textSoft, gap: 6),
        ),
        isTrue,
      );
    });
  });
}
