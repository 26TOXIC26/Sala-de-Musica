import 'package:app/app/theme/app_layout.dart';
import 'package:app/shared/widgets/responsive_layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// The building blocks of the wide layouts (bonus VI.1): a page asks the size of
// its space, keeps its content readable, and puts its cards in columns.

/// Shows [child] in a window [width] x [height] (1 pixel = 1 logical pixel).
Future<void> _show(
  WidgetTester tester,
  Widget child, {
  required double width,
  double height = 900,
}) async {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));
}

Widget _box(String key, {double height = 50}) {
  return SizedBox(key: Key(key), height: height);
}

void main() {
  group('ResponsiveBuilder', () {
    for (final (width, expected) in [
      (390.0, WindowSize.compact),
      (700.0, WindowSize.medium),
      (1000.0, WindowSize.expanded),
      (1440.0, WindowSize.large),
    ]) {
      testWidgets('a space $width wide is ${expected.name}', (tester) async {
        WindowSize? seen;
        await _show(
          tester,
          ResponsiveBuilder(
            builder: (context, size) {
              seen = size;
              return const SizedBox.shrink();
            },
          ),
          width: width,
        );
        expect(seen, expected);
      });
    }

    testWidgets('it reads its own space, not the window: 300 of a 1440 '
        'window is compact', (tester) async {
      WindowSize? seen;
      await _show(
        tester,
        Row(
          children: [
            SizedBox(
              width: 300,
              child: ResponsiveBuilder(
                builder: (context, size) {
                  seen = size;
                  return const SizedBox.shrink();
                },
              ),
            ),
          ],
        ),
        width: 1440,
      );
      expect(seen, WindowSize.compact);
    });

    testWidgets('a space with no limit (a row that scrolls sideways) is '
        'compact', (tester) async {
      WindowSize? seen;
      await _show(
        tester,
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            height: 10,
            child: ResponsiveBuilder(
              builder: (context, size) {
                seen = size;
                return const SizedBox(width: 10);
              },
            ),
          ),
        ),
        width: 1440,
      );
      expect(seen, WindowSize.compact);
    });
  });

  group('ContentWidth', () {
    testWidgets('on a phone the content keeps the whole width', (tester) async {
      await _show(tester, ContentWidth(child: _box('c')), width: 390);
      expect(tester.getRect(find.byKey(const Key('c'))).width, 390);
    });

    testWidgets('on a wide window it is at most maxWidth, in the middle, at '
        'the top', (tester) async {
      await _show(
        tester,
        ContentWidth(maxWidth: 600, child: _box('c')),
        width: 1400,
      );
      expect(
        tester.getRect(find.byKey(const Key('c'))),
        const Rect.fromLTWH(400, 0, 600, 50),
      );
    });

    testWidgets('the default is the reading width', (tester) async {
      await _show(tester, ContentWidth(child: _box('c')), width: 1400);
      expect(
        tester.getSize(find.byKey(const Key('c'))).width,
        AppLayout.readingMaxWidth,
      );
    });
  });

  group('ResponsiveGrid', () {
    test('columnsFor: as many columns of the minimum width as fit, at most '
        'the maximum', () {
      int columns(double width, {int max = 3}) => ResponsiveGrid.columnsFor(
        width,
        minItemWidth: 300,
        maxColumns: max,
        spacing: 24,
      );
      expect(columns(350), 1);
      expect(columns(623), 1);
      expect(columns(624), 2); // 300 + 24 + 300
      expect(columns(947), 2);
      expect(columns(948), 3); // 3 x 300 + 2 x 24
      expect(columns(5000), 3);
      expect(columns(5000, max: 5), 5);
      expect(columns(100), 1, reason: 'never less than one column');
      expect(columns(double.infinity), 1);
    });

    testWidgets('one column (a phone): the cards one under the other, '
        'runSpacing apart, the whole width (like a Column)', (tester) async {
      await _show(
        tester,
        ResponsiveGrid(
          runSpacing: 12,
          children: [_box('a'), _box('b'), _box('c')],
        ),
        width: 390,
      );
      expect(
        tester.getRect(find.byKey(const Key('a'))),
        const Rect.fromLTWH(0, 0, 390, 50),
      );
      expect(
        tester.getRect(find.byKey(const Key('b'))),
        const Rect.fromLTWH(0, 62, 390, 50),
      );
      expect(
        tester.getRect(find.byKey(const Key('c'))),
        const Rect.fromLTWH(0, 124, 390, 50),
      );
    });

    testWidgets('three columns: the cards share the width, spacing apart, '
        'and a short last row keeps the same widths', (tester) async {
      await _show(
        tester,
        ResponsiveGrid(
          minItemWidth: 300,
          spacing: 24,
          runSpacing: 16,
          children: [
            for (final key in ['a', 'b', 'c', 'd']) _box(key),
          ],
        ),
        width: 1000,
      );
      // (1000 - 2 x 24) / 3 = 317.33 each.
      const w = (1000 - 48) / 3;
      expect(
        tester.getRect(find.byKey(const Key('a'))),
        const Rect.fromLTWH(0, 0, w, 50),
      );
      expect(
        tester.getRect(find.byKey(const Key('c'))),
        const Rect.fromLTWH(2 * (w + 24), 0, w, 50),
      );
      expect(
        tester.getRect(find.byKey(const Key('d'))),
        const Rect.fromLTWH(0, 66, w, 50),
      );
    });

    testWidgets('equalHeight: the cards of a row get the height of the '
        'highest', (tester) async {
      await _show(
        tester,
        ResponsiveGrid(
          minItemWidth: 300,
          equalHeight: true,
          children: [
            Container(key: const Key('a'), height: 40),
            Container(
              key: const Key('b'),
              constraints: const BoxConstraints(minHeight: 90),
            ),
          ],
        ),
        width: 800,
      );
      expect(tester.getSize(find.byKey(const Key('a'))).height, 90);
      expect(tester.getSize(find.byKey(const Key('b'))).height, 90);
    });

    testWidgets('no card: nothing is drawn', (tester) async {
      await _show(tester, const ResponsiveGrid(children: []), width: 800);
      expect(find.byType(Row), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('TwoPane', () {
    Widget panes({double breakpoint = 840}) => TwoPane(
      breakpoint: breakpoint,
      startFlex: 2,
      endFlex: 3,
      gap: 20,
      stackedGap: 10,
      start: _box('start'),
      end: _box('end', height: 80),
    );

    testWidgets('narrow: start, then end under it, stackedGap apart', (
      tester,
    ) async {
      await _show(tester, panes(), width: 600);
      expect(
        tester.getRect(find.byKey(const Key('start'))),
        const Rect.fromLTWH(0, 0, 600, 50),
      );
      expect(
        tester.getRect(find.byKey(const Key('end'))),
        const Rect.fromLTWH(0, 60, 600, 80),
      );
    });

    testWidgets('wide: side by side with the flex shares, gap apart, both at '
        'the top', (tester) async {
      await _show(tester, panes(), width: 1020);
      // (1020 - 20) = 1000: 2 shares for the start (400), 3 for the end (600).
      expect(
        tester.getRect(find.byKey(const Key('start'))),
        const Rect.fromLTWH(0, 0, 400, 50),
      );
      expect(
        tester.getRect(find.byKey(const Key('end'))),
        const Rect.fromLTWH(420, 0, 600, 80),
      );
    });

    testWidgets('startWidth: the start is exactly that wide, the end takes '
        'the rest', (tester) async {
      await _show(
        tester,
        TwoPane(
          breakpoint: 700,
          startWidth: 340,
          gap: 24,
          start: _box('start'),
          end: _box('end'),
        ),
        width: 1000,
      );
      expect(
        tester.getRect(find.byKey(const Key('start'))),
        const Rect.fromLTWH(0, 0, 340, 50),
      );
      expect(
        tester.getRect(find.byKey(const Key('end'))),
        const Rect.fromLTWH(364, 0, 636, 50),
      );
    });

    testWidgets('the breakpoint itself is wide', (tester) async {
      await _show(tester, panes(breakpoint: 700), width: 700);
      expect(
        tester.getTopLeft(find.byKey(const Key('end'))).dy,
        0,
        reason: 'side by side',
      );
    });
  });
}
