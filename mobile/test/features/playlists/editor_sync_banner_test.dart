import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/features/playlists/editor_sync_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The bar *Real-time sync active* (mini phase 5.8): Figma `1:57`, 350 x 40: 8 inside, a
// box of 24 with a green pulse, 8, the words, and *Live* with a cyan dot on the right.

Widget _banner({String? text}) {
  return cardPage(
    Align(
      alignment: Alignment.topLeft,
      child: text == null
          ? const EditorSyncBanner()
          : EditorSyncBanner(text: text),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('EditorSyncBanner', () {
    testWidgets('is 350 x 40', (tester) async {
      await tester.pumpWidget(_banner());

      expect(
        tester.getRect(find.byType(EditorSyncBanner)),
        const Rect.fromLTWH(0, 0, 350, 40),
      );
    });

    testWidgets(
      'has the text field color, corners of 8 and a very light shadow',
      (tester) async {
        await tester.pumpWidget(_banner());

        final decoration = decorationAround(tester, find.text('Live'));
        expect(decoration.color, AppColors.surfaceTextField);
        expect(decoration.borderRadius, BorderRadius.circular(8));
        expect(decoration.boxShadow, AppShadows.subtle);
      },
    );

    testWidgets('the words of Figma, green, 32 from the left edge', (
      tester,
    ) async {
      await tester.pumpWidget(_banner());

      final words = tester.getRect(find.text('Real-time sync active'));
      expect(words.left, 40);
      expect(words.height, 18);
      final style = styleOf(tester, 'Real-time sync active');
      expect(style.color, AppColors.statusSuccess);
      expect(style.fontSize, 12);
      expect(style.fontWeight, FontWeight.w500);
      expect(style.letterSpacing, 0.12);
    });

    testWidgets(
      'the pulse: a dot of 8 with a ring of 12 at 75 percent, in a box of '
      '24',
      (tester) async {
        await tester.pumpWidget(_banner());

        final dots = find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              (widget.decoration as BoxDecoration).color ==
                  AppColors.statusSuccess,
        );
        expect(dots, findsNWidgets(2));
        final ring = tester.getRect(dots.at(0));
        final dot = tester.getRect(dots.at(1));
        expect(ring.size, const Size(12, 12));
        expect(dot.size, const Size(8, 8));
        expect(ring.center, dot.center);
        expect(dot.center, const Offset(8 + 12, 20));
        expect(
          tester
              .widget<Opacity>(
                find.ancestor(of: dots.at(0), matching: find.byType(Opacity)),
              )
              .opacity,
          0.75,
        );
      },
    );

    testWidgets('Live: a cyan dot of 8, 6 before the word, at the right edge', (
      tester,
    ) async {
      await tester.pumpWidget(_banner());

      final live = tester.getRect(find.text('Live'));
      expect(live.right, 342);
      expect(live.height, 16);
      final dot = tester.getRect(
        find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              (widget.decoration as BoxDecoration).color ==
                  AppColors.actionPrimary,
        ),
      );
      expect(dot.size, const Size(8, 8));
      expect(live.left - dot.right, 6);
      final style = styleOf(tester, 'Live');
      expect(style.color, AppColors.textSoft);
      expect(style.height, closeTo(16 / 12, 0.0001));
      expect(style.letterSpacing, 0.24);
    });

    testWidgets('other words can be given, and a long text is cut', (
      tester,
    ) async {
      await tester.pumpWidget(_banner(text: 'Reconnecting… ' * 20));

      expect(tester.takeException(), isNull);
      final words = find.text('Reconnecting… ' * 20);
      expect(tester.widget<Text>(words).overflow, TextOverflow.ellipsis);
      expect(tester.getSize(words).height, 18);
      expect(tester.getRect(find.text('Live')).right, 342);
      // 8 between the words and the dot of Live.
      final dot = tester.getRect(
        find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              (widget.decoration as BoxDecoration).color ==
                  AppColors.actionPrimary,
        ),
      );
      expect(dot.left - tester.getRect(words).right, 8);
    });

    testWidgets('the dots are round', (tester) async {
      await tester.pumpWidget(_banner());

      final shapes = tester
          .widgetList<DecoratedBox>(
            find.byWidgetPredicate(
              (widget) =>
                  widget is DecoratedBox &&
                  (widget.decoration as BoxDecoration).shape == BoxShape.circle,
            ),
          )
          .length;
      expect(shapes, 3);
    });
  });
}
