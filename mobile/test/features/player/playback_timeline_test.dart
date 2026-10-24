import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/player/playback_timeline.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The progress line of the Now Playing page (Figma `1:2001`): 350 x 42, a line of 4 at
// 10 from the top, a handle of 12, the times at 24. The widget starts at (20, 20).

Future<void> _open(
  WidgetTester tester, {
  required Duration position,
  required Duration duration,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 350,
              child: PlaybackTimeline(position: position, duration: duration),
            ),
          ),
        ),
      ),
    ),
  );
}

/// The cyan part of the line.
Finder get _played => find.descendant(
  of: find.byType(FractionallySizedBox),
  matching: find.byType(ColoredBox),
);

/// The round handle.
Finder get _handle => find.byWidgetPredicate(
  (widget) =>
      widget is DecoratedBox &&
      widget.decoration is BoxDecoration &&
      (widget.decoration as BoxDecoration).shape == BoxShape.circle,
);

void main() {
  setUpAll(loadAppFonts);

  // Figma: 1:42 of 3:35 (47.4%; Figma draws the line at 47%, 164.5 of 350).
  const figmaPosition = Duration(minutes: 1, seconds: 42);
  const figmaLength = Duration(minutes: 3, seconds: 35);

  group('the look (Figma 1:2001)', () {
    testWidgets('the block is 350 x 42', (tester) async {
      await _open(tester, position: figmaPosition, duration: figmaLength);

      expect(
        tester.getRect(find.byType(PlaybackTimeline)),
        const Rect.fromLTWH(20, 20, 350, 42),
      );
    });

    testWidgets('the line is 350 x 4, 10 under the top, in the card color', (
      tester,
    ) async {
      await _open(tester, position: figmaPosition, duration: figmaLength);

      final line = find
          .ancestor(of: _played, matching: find.byType(ClipRRect))
          .first;
      expect(tester.getRect(line), const Rect.fromLTWH(20, 30, 350, 4));
      expect(
        tester.widget<ClipRRect>(line).borderRadius,
        BorderRadius.circular(2),
      );
      expect(
        tester
            .widget<ColoredBox>(
              find
                  .descendant(of: line, matching: find.byType(ColoredBox))
                  .first,
            )
            .color,
        AppColors.surfaceCard,
      );
    });

    testWidgets('1:42 of 3:35: the played part is 47.4% of 350, in cyan', (
      tester,
    ) async {
      await _open(tester, position: figmaPosition, duration: figmaLength);

      expect(tester.getSize(_played).width, closeTo(350 * 102 / 215, 0.01));
      expect(tester.getSize(_played).height, 4);
      expect(tester.getTopLeft(_played), const Offset(20, 30));
      expect(tester.widget<ColoredBox>(_played).color, AppColors.actionPrimary);
    });

    testWidgets('the handle is 12 round, cyan, with a glow, in the middle of '
        'the end of the played part', (tester) async {
      await _open(tester, position: figmaPosition, duration: figmaLength);

      final rect = tester.getRect(_handle);
      expect(rect.size, const Size(12, 12));
      // Figma: y 2 to 14 in the block of 16 (which is 4 down); the middle is at the end
      // of the played part.
      expect(rect.center.dx - 20, closeTo(350 * 102 / 215, 0.01));
      expect(rect.top, 26);
      final decoration =
          tester.widget<DecoratedBox>(_handle).decoration as BoxDecoration;
      expect(decoration.color, AppColors.actionPrimary);
      expect(decoration.boxShadow, AppShadows.scrubberGlow);
    });

    testWidgets(
      'the times are Inter Regular 12, soft, a line of 18, at the two '
      'ends, 24 under the top',
      (tester) async {
        await _open(tester, position: figmaPosition, duration: figmaLength);

        final left = tester.getRect(find.text('1:42'));
        final right = tester.getRect(find.text('3:35'));
        expect(left.left, 20);
        expect(right.right, 370);
        expect(left.top, 20 + 24);
        expect(left.height, 18);
        for (final label in ['1:42', '3:35']) {
          final style = tester.widget<Text>(find.text(label)).style!;
          expect(style.fontFamily, 'Inter', reason: label);
          expect(style.fontSize, 12, reason: label);
          expect(style.fontWeight, FontWeight.w400, reason: label);
          expect(style.color, AppColors.textSoft, reason: label);
          expect(style.letterSpacing, 0.12, reason: label);
          expect(style.height! * style.fontSize!, closeTo(18, 0.001));
        }
      },
    );
  });

  group('the numbers', () {
    testWidgets('a preview: 0:12 of 0:30', (tester) async {
      await _open(
        tester,
        position: const Duration(seconds: 12),
        duration: const Duration(seconds: 30),
      );

      expect(find.text('0:12'), findsOneWidget);
      expect(find.text('0:30'), findsOneWidget);
      expect(tester.getSize(_played).width, closeTo(350 * 12 / 30, 0.01));
    });

    testWidgets('the start: nothing played, the handle is half outside on the '
        'left', (tester) async {
      await _open(
        tester,
        position: Duration.zero,
        duration: const Duration(seconds: 30),
      );

      expect(tester.getSize(_played).width, 0);
      expect(tester.getRect(_handle).left, 14);
    });

    testWidgets(
      'the end: all played, the handle is half outside on the right',
      (tester) async {
        await _open(
          tester,
          position: const Duration(seconds: 30),
          duration: const Duration(seconds: 30),
        );

        expect(tester.getSize(_played).width, 350);
        expect(tester.getRect(_handle).right, 376);
      },
    );

    testWidgets('a position after the end, or an unknown length, stays inside '
        'the line', (tester) async {
      await _open(
        tester,
        position: const Duration(seconds: 45),
        duration: const Duration(seconds: 30),
      );
      expect(tester.getSize(_played).width, 350);

      await _open(
        tester,
        position: const Duration(seconds: 5),
        duration: Duration.zero,
      );
      expect(tester.getSize(_played).width, 0);
      expect(find.text('0:05'), findsOneWidget);
      expect(find.text('0:00'), findsOneWidget);
    });
  });

  testWidgets('a screen reader hears the position, once', (tester) async {
    final handle = tester.ensureSemantics();
    await _open(
      tester,
      position: const Duration(seconds: 12),
      duration: const Duration(seconds: 30),
    );

    final node = tester.getSemantics(
      find.bySemanticsLabel('Playback position'),
    );
    expect(node.value, '0:12 of 0:30');
    // The two times and the line are not read one by one.
    expect(find.bySemanticsLabel('0:12'), findsNothing);
    expect(find.bySemanticsLabel('0:30'), findsNothing);
    handle.dispose();
  });
}
