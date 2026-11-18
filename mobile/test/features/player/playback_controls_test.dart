import 'dart:ui' show Tristate;

import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/player/playback_controls.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/shared/widgets/live_badge.dart';

// The player row of the Now Playing page (Figma `1:1972`): 350 wide, 68 high with 4 of
// room on top; shuffle 40, previous 44, play 64, next 44, repeat 40, with 25.5 between.
// The row starts at (20, 20) here.

Future<void> _open(
  WidgetTester tester, {
  bool isPlaying = true,
  bool isPreparing = false,
  VoidCallback? onPlayPause,
  VoidCallback? onShuffle,
  VoidCallback? onPrevious,
  VoidCallback? onNext,
  VoidCallback? onRepeat,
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
              child: PlaybackControls(
                isPlaying: isPlaying,
                isPreparing: isPreparing,
                onPlayPause: onPlayPause ?? () {},
                onShuffle: onShuffle,
                onPrevious: onPrevious,
                onNext: onNext,
                onRepeat: onRepeat,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> _openAll(WidgetTester tester, {bool isPlaying = true}) {
  void nothing() {}
  return _open(
    tester,
    isPlaying: isPlaying,
    onShuffle: nothing,
    onPrevious: nothing,
    onNext: nothing,
    onRepeat: nothing,
  );
}

Finder _button(String label) => find.descendant(
  of: find.bySemanticsLabel(label),
  matching: find.byType(InkWell),
);

/// A size, up to a thousandth of a pixel (Figma writes 13.3333).
Matcher _size(double width, double height) => predicate<Size>(
  (size) =>
      (size.width - width).abs() < 0.001 &&
      (size.height - height).abs() < 0.001,
  'is ${width}x$height',
);

Finder _icon(String file) => find.byWidgetPredicate(
  (widget) =>
      widget is SvgPicture && widget.bytesLoader.toString().contains(file),
);

void main() {
  group('the look (Figma 1:1972)', () {
    testWidgets('the row is 350 x 68', (tester) async {
      await _openAll(tester);

      expect(
        tester.getRect(find.byType(PlaybackControls)),
        const Rect.fromLTWH(20, 20, 350, 68),
      );
    });

    testWidgets('the 5 buttons: 40, 44, 64, 44, 40 round, 25.5 apart, in the '
        'middle of the 64 under the 4', (tester) async {
      final handle = tester.ensureSemantics();
      await _openAll(tester);

      final rects = [
        for (final label in [
          'Shuffle',
          'Previous song',
          'Pause preview',
          'Next song',
          'Repeat',
        ])
          tester.getRect(_button(label)),
      ];
      // Figma (x from the row, y from its top): 8,16 40 | 73.5,14 44 | 143,4 64 |
      // 232.5,14 44 | 302,16 40.
      expect(rects[0], const Rect.fromLTWH(28, 36, 40, 40));
      expect(rects[1], const Rect.fromLTWH(93.5, 34, 44, 44));
      expect(rects[2], const Rect.fromLTWH(163, 24, 64, 64));
      expect(rects[3], const Rect.fromLTWH(252.5, 34, 44, 44));
      expect(rects[4], const Rect.fromLTWH(322, 36, 40, 40));
      handle.dispose();
    });

    testWidgets(
      'the icons: soft 13.33 and 15 x 16.67 at the ends, light 13 x 12 '
      'on the steps',
      (tester) async {
        await _openAll(tester);

        Size sizeOf(String file) => tester.getSize(_icon(file));
        ColorFilter? colorOf(String file) =>
            tester.widget<SvgPicture>(_icon(file)).colorFilter;

        expect(sizeOf('shuffle_13.svg'), _size(13.3333, 13.3333));
        expect(sizeOf('repeat_15.svg'), _size(15, 16.6667));
        expect(sizeOf('skip_back_13.svg'), const Size(13, 12));
        expect(sizeOf('skip_forward_13.svg'), const Size(13, 12));
        for (final file in ['shuffle_13.svg', 'repeat_15.svg']) {
          expect(
            colorOf(file),
            const ColorFilter.mode(AppColors.textSoft, BlendMode.srcIn),
            reason: file,
          );
        }
        for (final file in ['skip_back_13.svg', 'skip_forward_13.svg']) {
          expect(
            colorOf(file),
            const ColorFilter.mode(AppColors.textPrimary, BlendMode.srcIn),
            reason: file,
          );
        }
      },
    );

    testWidgets('previous and next: the chip color, a light shadow; the ends '
        'have no background', (tester) async {
      final handle = tester.ensureSemantics();
      await _openAll(tester);

      BoxDecoration? decorationAround(String label) {
        final boxes = find.ancestor(
          of: _button(label),
          matching: find.byType(DecoratedBox),
        );
        for (final box in tester.widgetList<DecoratedBox>(boxes)) {
          final decoration = box.decoration;
          if (decoration is BoxDecoration &&
              decoration.shape == BoxShape.circle) {
            return decoration;
          }
        }
        return null;
      }

      for (final label in ['Previous song', 'Next song']) {
        final decoration = decorationAround(label)!;
        expect(decoration.color, AppColors.surfaceChip, reason: label);
        expect(decoration.boxShadow, AppShadows.subtle, reason: label);
      }
      expect(decorationAround('Shuffle'), isNull);
      expect(decorationAround('Repeat'), isNull);
      handle.dispose();
    });

    testWidgets('the big button is cyan with a glow and a dark icon of 20: '
        'two bars while it plays, a hollow triangle at rest', (tester) async {
      final handle = tester.ensureSemantics();
      await _openAll(tester);

      final decoration =
          tester
                  .widget<DecoratedBox>(
                    find
                        .ancestor(
                          of: _button('Pause preview'),
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;
      expect(decoration.color, AppColors.actionPrimary);
      expect(decoration.shape, BoxShape.circle);
      expect(decoration.boxShadow, AppShadows.largePlayGlow);

      expect(_icon('pause_20.svg'), findsOneWidget);
      expect(_icon('play_20.svg'), findsNothing);
      expect(tester.getSize(_icon('pause_20.svg')), _size(19.8333, 19.8333));
      expect(
        tester.widget<SvgPicture>(_icon('pause_20.svg')).colorFilter,
        const ColorFilter.mode(AppColors.textOnPrimary, BlendMode.srcIn),
      );

      await _openAll(tester, isPlaying: false);
      expect(_icon('play_20.svg'), findsOneWidget);
      expect(_icon('pause_20.svg'), findsNothing);
      expect(
        tester.widget<SvgPicture>(_icon('play_20.svg')).colorFilter,
        const ColorFilter.mode(AppColors.textOnPrimary, BlendMode.srcIn),
      );
      handle.dispose();
    });

    testWidgets('while the preview is fetched: a dark spinner of 24, no icon', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _open(tester, isPreparing: true);

      final spinner = tester.widget<CircularProgressIndicator>(
        find.byType(CircularProgressIndicator),
      );
      expect(spinner.color, AppColors.textOnPrimary);
      expect(
        tester.getSize(
          find
              .ancestor(
                of: find.byType(CircularProgressIndicator),
                matching: find.byType(SizedBox),
              )
              .first,
        ),
        const Size(24, 24),
      );
      expect(_icon('pause_20.svg'), findsNothing);
      expect(_icon('play_20.svg'), findsNothing);
      expect(find.bySemanticsLabel('Loading preview'), findsOneWidget);
      handle.dispose();
    });
  });

  group('a button that is not given is not drawn', () {
    testWidgets('only the big button: it is in the middle', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester);

      expect(find.bySemanticsLabel('Shuffle'), findsNothing);
      expect(find.bySemanticsLabel('Previous song'), findsNothing);
      expect(find.bySemanticsLabel('Next song'), findsNothing);
      expect(find.bySemanticsLabel('Repeat'), findsNothing);
      // The middle of the 350 (20 + 175 = 195).
      expect(tester.getRect(_button('Pause preview')).center.dx, 195);
      handle.dispose();
    });

    testWidgets(
      'previous and next only: still 25.5 apart, still in the middle',
      (tester) async {
        final handle = tester.ensureSemantics();
        void nothing() {}
        await _open(tester, onPrevious: nothing, onNext: nothing);

        final previous = tester.getRect(_button('Previous song'));
        final play = tester.getRect(_button('Pause preview'));
        final next = tester.getRect(_button('Next song'));
        expect(play.left - previous.right, 25.5);
        expect(next.left - play.right, 25.5);
        expect(play.center.dx, 195);
        expect(find.bySemanticsLabel('Shuffle'), findsNothing);
        handle.dispose();
      },
    );

    testWidgets('each button comes back when it is given', (tester) async {
      final handle = tester.ensureSemantics();
      void nothing() {}
      for (final (label, shuffle, previous, next, repeat) in [
        ('Shuffle', nothing, null, null, null),
        ('Previous song', null, nothing, null, null),
        ('Next song', null, null, nothing, null),
        ('Repeat', null, null, null, nothing),
      ]) {
        await _open(
          tester,
          onShuffle: shuffle,
          onPrevious: previous,
          onNext: next,
          onRepeat: repeat,
        );
        expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
        expect(
          find.bySemanticsLabel(
            RegExp('Shuffle|Previous song|Next song|Repeat'),
          ),
          findsOneWidget,
          reason: label,
        );
      }
      handle.dispose();
    });
  });

  group('the taps', () {
    testWidgets('each button calls its own callback', (tester) async {
      final handle = tester.ensureSemantics();
      final taps = <String>[];
      await _open(
        tester,
        onPlayPause: () => taps.add('play'),
        onShuffle: () => taps.add('shuffle'),
        onPrevious: () => taps.add('previous'),
        onNext: () => taps.add('next'),
        onRepeat: () => taps.add('repeat'),
      );

      for (final label in [
        'Shuffle',
        'Previous song',
        'Pause preview',
        'Next song',
        'Repeat',
      ]) {
        await tester.tap(_button(label));
      }

      expect(taps, ['shuffle', 'previous', 'play', 'next', 'repeat']);
      handle.dispose();
    });

    testWidgets('a screen reader: every button is a button of its own', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _openAll(tester, isPlaying: false);

      for (final (label, size) in [
        ('Shuffle', const Size(40, 40)),
        ('Previous song', const Size(44, 44)),
        ('Play preview', const Size(64, 64)),
        ('Next song', const Size(44, 44)),
        ('Repeat', const Size(40, 40)),
      ]) {
        final node = tester.getSemantics(find.bySemanticsLabel(label));
        expect(node.rect.size, size, reason: label);
        final data = node.getSemanticsData();
        expect(data.flagsCollection.isButton, isTrue, reason: label);
        expect(data.flagsCollection.isEnabled, Tristate.isTrue, reason: label);
      }
      handle.dispose();
    });
  });

  group('the song of a live room (2026-11-18)', () {
    testWidgets(
      'has no buttons, only the badge LIVE in the middle, and the row keeps its height',
      (tester) async {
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
                    child: PlaybackControls(
                      live: true,
                      isPlaying: true,
                      onPlayPause: () {},
                      onNext: () {},
                      onPrevious: () {},
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.byType(LiveBadge), findsOneWidget);
        expect(find.byType(SvgPicture), findsNothing);
        expect(find.byType(InkWell), findsNothing);
        final row = tester.getRect(find.byType(PlaybackControls));
        expect(row.height, 68);
        expect(
          tester.getCenter(find.byType(LiveBadge)).dx,
          closeTo(row.center.dx, 0.5),
        );
      },
    );
  });
}
