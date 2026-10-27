import 'package:app/app/theme/app_colors.dart';
import 'package:app/shared/widgets/app_segmented_control.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The numbers come from the Tabs component of Figma (`17:51395`, the variant *04 Editor*): 350
// wide and 48 high, the page color with corners of 12, 4 inside, two options 4 apart (169 wide
// and 40 high each, corners of 8). The open one has the raised color and cyan words.

Widget _page({
  int selected = 0,
  ValueChanged<int>? onSelected,
  List<String> labels = const ['Editor', 'Viewer'],
  double width = 350,
}) {
  return cardPage(
    Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: width,
        child: AppSegmentedControl(
          labels: labels,
          selectedIndex: selected,
          onSelected: onSelected,
        ),
      ),
    ),
  );
}

Rect _option(WidgetTester tester, String label) {
  return tester.getRect(
    find.ancestor(of: find.text(label), matching: find.byType(SizedBox)).first,
  );
}

BoxDecoration _optionBox(WidgetTester tester, String label) =>
    decorationAround(tester, find.text(label));

void main() {
  setUpAll(loadAppFonts);

  group('the track', () {
    testWidgets('is as wide as its space and 48 high', (tester) async {
      await tester.pumpWidget(_page());

      expect(
        tester.getRect(find.byType(AppSegmentedControl)),
        const Rect.fromLTWH(0, 0, 350, 48),
      );
    });

    testWidgets('has the page color and corners of 12', (tester) async {
      await tester.pumpWidget(_page());

      final track =
          tester
                  .widget<DecoratedBox>(
                    find
                        .descendant(
                          of: find.byType(AppSegmentedControl),
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;
      expect(track.color, AppColors.backgroundPage);
      expect(track.borderRadius, BorderRadius.circular(12));
    });
  });

  group('the options', () {
    testWidgets('two options: 169 wide, 40 high, 4 inside and 4 apart', (
      tester,
    ) async {
      await tester.pumpWidget(_page());

      expect(_option(tester, 'Editor'), const Rect.fromLTWH(4, 4, 169, 40));
      expect(_option(tester, 'Viewer'), const Rect.fromLTWH(177, 4, 169, 40));
    });

    testWidgets('three options share the space the same way', (tester) async {
      await tester.pumpWidget(_page(labels: const ['One', 'Two', 'Three']));

      // 350 - 8 inside - 2 x 4 between = 334, a third each.
      final width = 334 / 3;
      expect(_option(tester, 'One').width, closeTo(width, 0.001));
      expect(_option(tester, 'Two').left, closeTo(4 + width + 4, 0.001));
      expect(
        _option(tester, 'Three').left,
        closeTo(4 + 2 * (width + 4), 0.001),
      );
    });

    testWidgets('the words are in the middle: Inter Medium 14', (tester) async {
      await tester.pumpWidget(_page());

      expect(
        tester.getCenter(find.text('Editor')),
        _option(tester, 'Editor').center,
      );
      final style = styleOf(tester, 'Viewer');
      expect(style.fontSize, 14);
      expect(style.fontWeight, FontWeight.w500);
    });

    testWidgets('the open option: the raised color, corners of 8, cyan words', (
      tester,
    ) async {
      await tester.pumpWidget(_page());

      final box = _optionBox(tester, 'Editor');
      expect(box.color, AppColors.surfaceRaised);
      expect(box.borderRadius, BorderRadius.circular(8));
      expect(styleOf(tester, 'Editor').color, AppColors.accentCyan);
    });

    testWidgets('the other option: no color, corners of 8, soft words', (
      tester,
    ) async {
      await tester.pumpWidget(_page());

      final box = _optionBox(tester, 'Viewer');
      expect(box.color, AppColors.surfaceTransparent);
      expect(box.borderRadius, BorderRadius.circular(8));
      expect(styleOf(tester, 'Viewer').color, AppColors.textSoft);
    });

    testWidgets('the second option open: the looks change places', (
      tester,
    ) async {
      await tester.pumpWidget(_page(selected: 1));

      expect(_optionBox(tester, 'Viewer').color, AppColors.surfaceRaised);
      expect(styleOf(tester, 'Viewer').color, AppColors.accentCyan);
      expect(_optionBox(tester, 'Editor').color, AppColors.surfaceTransparent);
      expect(styleOf(tester, 'Editor').color, AppColors.textSoft);
    });

    testWidgets('a long word is cut with … on one line', (tester) async {
      final long = 'Everybody ' * 8;
      await tester.pumpWidget(_page(labels: [long.trim(), 'Viewer']));

      final text = tester.widget<Text>(find.text(long.trim()));
      expect(text.maxLines, 1);
      expect(text.overflow, TextOverflow.ellipsis);
      expect(tester.takeException(), isNull);
    });
  });

  group('a tap', () {
    testWidgets('on an option gives its number', (tester) async {
      final taps = <int>[];
      await tester.pumpWidget(_page(onSelected: taps.add));

      await tester.tap(find.text('Viewer'));
      await tester.tap(find.text('Editor'));

      expect(taps, [1, 0]);
    });

    testWidgets('on the free part of an option counts too', (tester) async {
      final taps = <int>[];
      await tester.pumpWidget(_page(onSelected: taps.add));

      await tester.tapAt(
        _option(tester, 'Viewer').topLeft + const Offset(3, 3),
      );

      expect(taps, [1]);
    });

    testWidgets('on the track between the options does nothing', (
      tester,
    ) async {
      final taps = <int>[];
      await tester.pumpWidget(_page(onSelected: taps.add));

      await tester.tapAt(const Offset(175, 24));

      expect(taps, isEmpty);
    });

    testWidgets('without onSelected does nothing and does not break', (
      tester,
    ) async {
      await tester.pumpWidget(_page());

      await tester.tap(find.text('Viewer'));
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(_optionBox(tester, 'Editor').color, AppColors.surfaceRaised);
    });

    testWidgets('the options show the hand of a mouse only when they work', (
      tester,
    ) async {
      Finder hands() => find.descendant(
        of: find.byType(AppSegmentedControl),
        matching: find.byType(MouseRegion),
      );
      await tester.pumpWidget(_page());
      expect(hands(), findsNothing);

      await tester.pumpWidget(_page(onSelected: (_) {}));
      expect(hands(), findsNWidgets(2));
      expect(
        tester.widget<MouseRegion>(hands().first).cursor,
        SystemMouseCursors.click,
      );
    });
  });

  group('a screen reader', () {
    testWidgets(
      'hears each option as a button with its words and if it is open',
      (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(_page(onSelected: (_) {}));

        expect(
          tester.getSemantics(find.bySemanticsLabel('Editor')),
          isSemantics(
            label: 'Editor',
            isButton: true,
            isSelected: true,
            hasTapAction: true,
          ),
        );
        expect(
          tester.getSemantics(find.bySemanticsLabel('Viewer')),
          isSemantics(
            label: 'Viewer',
            isButton: true,
            isSelected: false,
            hasTapAction: true,
          ),
        );
        handle.dispose();
      },
    );

    testWidgets('an option without a tap is still a button that can be read', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_page());

      final node = tester.getSemantics(find.bySemanticsLabel('Viewer'));
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isFalse);
      expect(node.label, 'Viewer');
      handle.dispose();
    });

    testWidgets(
      'each option is a node of its own: 169 x 40, also under a parent with words',
      (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          cardPage(
            SizedBox(
              width: 350,
              height: 200,
              child: Semantics(
                label: 'The page',
                child: Align(
                  alignment: Alignment.topLeft,
                  child: SizedBox(
                    width: 350,
                    child: AppSegmentedControl(
                      labels: const ['Editor', 'Viewer'],
                      selectedIndex: 0,
                      onSelected: (_) {},
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        for (final label in ['Editor', 'Viewer']) {
          final node = tester.getSemantics(find.bySemanticsLabel(label));
          expect(node.rect.size, const Size(169, 40), reason: label);
        }
        handle.dispose();
      },
    );
  });
}
