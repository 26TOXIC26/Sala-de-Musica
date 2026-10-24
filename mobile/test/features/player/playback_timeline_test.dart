import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/player/playback_timeline.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The progress line of the Now Playing page (Figma `1:2001`): 350 x 42, a line of 4 at
// 10 from the top, a handle of 12, the times at 24. The widget starts at (20, 20).

Future<void> _open(
  WidgetTester tester, {
  required Duration position,
  required Duration duration,
  ValueChanged<Duration>? onSeek,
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
              child: PlaybackTimeline(
                position: position,
                duration: duration,
                onSeek: onSeek,
              ),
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

    testWidgets(
      'the length is rounded, the time played is cut: a Deezer preview '
      'of 29.99 seconds says 0:30',
      (tester) async {
        await _open(
          tester,
          position: const Duration(milliseconds: 29500),
          duration: const Duration(milliseconds: 29988),
        );

        expect(find.text('0:30'), findsOneWidget);
        expect(find.text('0:29'), findsOneWidget);

        await _open(
          tester,
          position: const Duration(milliseconds: 12999),
          duration: const Duration(milliseconds: 30400),
        );
        expect(find.text('0:12'), findsOneWidget);
        expect(find.text('0:30'), findsOneWidget);
      },
    );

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

  group('seeking (3.6)', () {
    const length = Duration(seconds: 30);

    /// The middle of the line (it is at y 32: 20 + 4 + 8).
    Offset onLine(double dx) => Offset(20 + dx, 32);

    testWidgets('a tap on the middle of the line goes to the middle of the '
        'preview', (tester) async {
      final places = <Duration>[];
      await _open(
        tester,
        position: const Duration(seconds: 3),
        duration: length,
        onSeek: places.add,
      );

      await tester.tapAt(onLine(175));

      expect(places, [const Duration(seconds: 15)]);
    });

    testWidgets('a tap at the two ends and at a quarter', (tester) async {
      final places = <Duration>[];
      await _open(
        tester,
        position: const Duration(seconds: 3),
        duration: length,
        onSeek: places.add,
      );

      await tester.tapAt(onLine(0.5));
      await tester.tapAt(onLine(87.5));
      await tester.tapAt(onLine(349.5));

      expect(places[0], lessThan(const Duration(milliseconds: 200)));
      expect(places[1], const Duration(milliseconds: 7500));
      expect(places[2], greaterThan(const Duration(milliseconds: 29700)));
    });

    testWidgets('the place that reacts is 24 high: the line with 4 over and 4 '
        'under it; the times do not react', (tester) async {
      final places = <Duration>[];
      await _open(
        tester,
        position: Duration.zero,
        duration: length,
        onSeek: places.add,
      );

      await tester.tapAt(const Offset(195, 20.5));
      await tester.tapAt(const Offset(195, 43.5));
      expect(places, hasLength(2));

      await tester.tapAt(const Offset(195, 44.5));
      await tester.tapAt(const Offset(195, 19));
      await tester.tap(find.text('0:00'));
      expect(places, hasLength(2));
    });

    testWidgets('a drag moves the handle and the first time with the finger, '
        'and seeks once, when the finger is lifted', (tester) async {
      final places = <Duration>[];
      await _open(
        tester,
        position: const Duration(seconds: 3),
        duration: length,
        onSeek: places.add,
      );

      final finger = await tester.startGesture(onLine(70));
      // Two moves: the first one starts the drag, the next ones update it.
      await finger.moveTo(onLine(100));
      await finger.moveTo(onLine(150));
      await finger.moveTo(onLine(210));
      await tester.pump();

      // 210 of 350 is 0.6, which is 18 seconds.
      expect(tester.getRect(_handle).center.dx, closeTo(20 + 210, 0.5));
      expect(tester.getSize(_played).width, closeTo(210, 0.5));
      expect(find.text('0:18'), findsOneWidget);
      expect(find.text('0:03'), findsNothing);
      expect(places, isEmpty);

      await finger.up();
      await tester.pump();

      expect(places, [const Duration(seconds: 18)]);
      // The line is the player's again: it says 0:03 until the player says better.
      expect(find.text('0:03'), findsOneWidget);
      expect(tester.getSize(_played).width, closeTo(35, 0.5));
    });

    testWidgets('a drag past the two ends stays on the line', (tester) async {
      final places = <Duration>[];
      await _open(
        tester,
        position: Duration.zero,
        duration: length,
        onSeek: places.add,
      );

      var finger = await tester.startGesture(onLine(100));
      await finger.moveTo(onLine(500));
      await tester.pump();
      expect(tester.getSize(_played).width, 350);
      await finger.up();

      finger = await tester.startGesture(onLine(100));
      await finger.moveTo(onLine(-120));
      await tester.pump();
      expect(tester.getSize(_played).width, 0);
      await finger.up();

      expect(places, [length, Duration.zero]);
    });

    testWidgets('a drag that the system cancels ends where the finger was (the '
        'line is not left stuck)', (tester) async {
      final places = <Duration>[];
      await _open(
        tester,
        position: const Duration(seconds: 3),
        duration: length,
        onSeek: places.add,
      );

      final finger = await tester.startGesture(onLine(70));
      await finger.moveTo(onLine(210));
      await tester.pump();
      await finger.cancel();
      await tester.pump();

      expect(places, [const Duration(seconds: 18)]);
      // The line is the player's again.
      expect(find.text('0:03'), findsOneWidget);
    });

    testWidgets('a preview whose length is not known cannot be moved', (
      tester,
    ) async {
      final places = <Duration>[];
      await _open(
        tester,
        position: Duration.zero,
        duration: Duration.zero,
        onSeek: places.add,
      );

      await tester.tapAt(onLine(100));
      final finger = await tester.startGesture(onLine(100));
      await finger.moveTo(onLine(200));
      await finger.up();

      expect(places, isEmpty);
    });

    testWidgets('without onSeek a tap and a drag do nothing', (tester) async {
      await _open(
        tester,
        position: const Duration(seconds: 3),
        duration: length,
      );

      await tester.tapAt(onLine(300));
      final finger = await tester.startGesture(onLine(70));
      await finger.moveTo(onLine(300));
      await tester.pump();

      expect(tester.getSize(_played).width, closeTo(35, 0.5));
      expect(find.text('0:03'), findsOneWidget);
      await finger.up();
    });

    testWidgets('a screen reader finds a slider: increase is 5 seconds on, '
        'decrease 5 seconds back', (tester) async {
      final handle = tester.ensureSemantics();
      final places = <Duration>[];
      await _open(
        tester,
        position: const Duration(seconds: 12),
        duration: length,
        onSeek: places.add,
      );

      final node = tester.getSemantics(
        find.bySemanticsLabel('Playback position'),
      );
      final data = node.getSemanticsData();
      expect(data.flagsCollection.isSlider, isTrue);
      expect(data.value, '0:12 of 0:30');
      expect(data.increasedValue, '0:17');
      expect(data.decreasedValue, '0:07');

      tester.semantics.increase(find.semantics.byLabel('Playback position'));
      tester.semantics.decrease(find.semantics.byLabel('Playback position'));

      expect(places, [const Duration(seconds: 17), const Duration(seconds: 7)]);
      handle.dispose();
    });

    testWidgets('increase and decrease stay inside the preview', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final places = <Duration>[];
      await _open(
        tester,
        position: const Duration(seconds: 28),
        duration: length,
        onSeek: places.add,
      );
      tester.semantics.increase(find.semantics.byLabel('Playback position'));
      expect(places.last, length);

      await _open(
        tester,
        position: const Duration(seconds: 2),
        duration: length,
        onSeek: places.add,
      );
      tester.semantics.decrease(find.semantics.byLabel('Playback position'));
      expect(places.last, Duration.zero);
      handle.dispose();
    });

    testWidgets('without onSeek it is not a slider and has no actions', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _open(
        tester,
        position: const Duration(seconds: 12),
        duration: length,
      );

      final data = tester
          .getSemantics(find.bySemanticsLabel('Playback position'))
          .getSemanticsData();
      expect(data.flagsCollection.isSlider, isFalse);
      expect(data.hasAction(SemanticsAction.increase), isFalse);
      expect(data.hasAction(SemanticsAction.decrease), isFalse);
      handle.dispose();
    });
  });
}
