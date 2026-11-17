import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/app_bottom_sheet.dart';
import 'package:app/shared/widgets/app_top_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

// The numbers come from the Figma component "Bottom sheet" (`17:52654`, the
// variant "Change password" in the frame `17:49383`): 390 wide, at least 644
// high, 12 above the handle, 6 between the parts, 24 under the content.

/// The content of the sheet in most tests: a box that we can find and measure.
const _contentKey = Key('sheet content');

/// A page with a button *Open* that opens a sheet with [child] in it. What the
/// sheet closes with goes to [onClosed].
Widget _host({
  Widget child = const SizedBox(key: _contentKey, height: 100),
  double minHeight = 644,
  VoidCallback? onClose,
  Widget? trailing,
  Widget? footer,
  void Function(String? result)? onClosed,
}) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Builder(
        builder: (context) {
          return Center(
            child: TextButton(
              onPressed: () async {
                final result = await showAppBottomSheet<String>(
                  context: context,
                  builder: (context) => AppBottomSheet(
                    title: 'Sheet title',
                    minHeight: minHeight,
                    onClose: onClose,
                    trailing: trailing,
                    footer: footer,
                    child: child,
                  ),
                );
                onClosed?.call(result);
              },
              child: const Text('Open'),
            ),
          );
        },
      ),
    ),
  );
}

/// A phone window: [width] x [height] logical pixels, one pixel per pixel.
void _window(WidgetTester tester, {double width = 390, double height = 844}) {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

Future<void> _open(WidgetTester tester) async {
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

/// The `Material` that the sheet is drawn on (card color, round corners).
Material _sheetMaterial(WidgetTester tester) {
  return tester.widget<Material>(
    find
        .ancestor(
          of: find.byType(AppBottomSheet),
          matching: find.byType(Material),
        )
        .first,
  );
}

void main() {
  group('the size', () {
    testWidgets('is 390 wide and 644 high at least, at the bottom of the '
        'screen (the top is 200 from the top, as in Figma)', (tester) async {
      _window(tester);
      await tester.pumpWidget(_host());
      await _open(tester);

      expect(
        tester.getRect(find.byType(AppBottomSheet)),
        const Rect.fromLTWH(0, 200, 390, 644),
      );
    });

    testWidgets('a content that is taller makes the sheet taller (it hugs its '
        'content, and the 644 is only the smallest height)', (tester) async {
      _window(tester);
      await tester.pumpWidget(
        _host(child: const SizedBox(key: _contentKey, height: 600)),
      );
      await _open(tester);

      // 12 + handle 4 + 6 + top bar 64 + 6 + content (24 + 600 + 32) + 24.
      expect(tester.getRect(find.byType(AppBottomSheet)).height, 772);
      expect(tester.getRect(find.byType(AppBottomSheet)).bottom, 844);
    });

    testWidgets('the smallest height is the one that the sheet gives (744 for '
        'the other sheets of the design)', (tester) async {
      _window(tester);
      await tester.pumpWidget(_host(minHeight: 744));
      await _open(tester);

      expect(tester.getRect(find.byType(AppBottomSheet)).height, 744);
    });

    testWidgets('on a screen that is too short the sheet takes all the room, '
        'and the content scrolls', (tester) async {
      _window(tester, height: 500);
      await tester.pumpWidget(
        _host(child: const SizedBox(key: _contentKey, height: 600)),
      );
      await _open(tester);

      expect(
        tester.getRect(find.byType(AppBottomSheet)),
        const Rect.fromLTWH(0, 0, 390, 500),
      );
      final before = tester.getTopLeft(find.byKey(_contentKey)).dy;
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.byKey(_contentKey)).dy,
        lessThan(before - 100),
        reason: 'the content moved up',
      );
      // The top bar stays where it is: only the content scrolls.
      expect(tester.getTopLeft(find.byType(AppTopBar)).dy, 22);
    });

    testWidgets('with the keyboard open the sheet goes up and stops above it', (
      tester,
    ) async {
      _window(tester);
      await tester.pumpWidget(_host());
      await _open(tester);
      expect(tester.getTopLeft(find.byType(AppTopBar)).dy, 222);

      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();

      // The room is 844 - 300 = 544 (less than 644): the sheet starts at the top
      // of the screen, 12 + 4 + 6 = 22 above its top bar, and the part of the
      // sheet that holds the content ends 24 above the keyboard.
      expect(tester.getTopLeft(find.byType(AppTopBar)).dy, 22);
      expect(
        tester.getRect(find.byType(SingleChildScrollView)).bottom,
        lessThanOrEqualTo(544 - 24),
      );
    });

    testWidgets('the sheet stops under the status bar of the phone', (
      tester,
    ) async {
      _window(tester);
      tester.view.padding = const FakeViewPadding(top: 47);
      addTearDown(tester.view.resetPadding);
      await tester.pumpWidget(
        _host(child: const SizedBox(key: _contentKey, height: 900)),
      );
      await _open(tester);

      // A content that is too tall: the sheet takes all the room under the
      // status bar (844 - 47), and the content scrolls.
      expect(
        tester.getRect(find.byType(AppBottomSheet)),
        const Rect.fromLTWH(0, 47, 390, 797),
      );
    });

    testWidgets('the line of the home button of the phone is added under the '
        'sheet (24 + 34)', (tester) async {
      _window(tester);
      tester.view.padding = const FakeViewPadding(bottom: 34);
      addTearDown(tester.view.resetPadding);
      await tester.pumpWidget(
        _host(child: const SizedBox(key: _contentKey, height: 600)),
      );
      await _open(tester);

      final sheet = tester.getRect(find.byType(AppBottomSheet));
      final scroll = tester.getRect(find.byType(SingleChildScrollView));
      expect(sheet.bottom - scroll.bottom, 24 + 34);
    });
  });

  group('the look', () {
    testWidgets('the card color, round top corners of 24, no shadow', (
      tester,
    ) async {
      _window(tester);
      await tester.pumpWidget(_host());
      await _open(tester);

      final sheet = _sheetMaterial(tester);
      expect(sheet.color, AppColors.surfaceCard);
      expect(
        sheet.shape,
        const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      );
      expect(sheet.elevation, 0);
      // The round corners cut what is inside (a field, a picture).
      expect(sheet.clipBehavior, Clip.antiAlias);
    });

    testWidgets('the page behind is dimmed with the page color at 60%', (
      tester,
    ) async {
      _window(tester);
      await tester.pumpWidget(_host());
      await _open(tester);

      final barrier = tester.widget<ModalBarrier>(
        find.byType(ModalBarrier).last,
      );
      expect(barrier.color, AppColors.overlayDimmed);
    });

    testWidgets('the handle is 40 x 4, round, half see-through, centered, 12 '
        'under the top of the sheet', (tester) async {
      _window(tester);
      await tester.pumpWidget(_host());
      await _open(tester);

      final handle = find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).borderRadius ==
                BorderRadius.circular(999),
      );
      expect(handle, findsOneWidget);
      expect(tester.getRect(handle), const Rect.fromLTWH(175, 200 + 12, 40, 4));
      expect(
        ((tester.widget<DecoratedBox>(handle).decoration) as BoxDecoration)
            .color,
        AppColors.textSoft.withValues(alpha: 0.5),
      );
    });

    testWidgets('the top bar is 64 high, 6 under the handle: the arrow goes '
        'down, and it is called Close', (tester) async {
      _window(tester);
      await tester.pumpWidget(_host());
      await _open(tester);

      // 200 + 12 + 4 + 6.
      expect(
        tester.getRect(find.byType(AppTopBar)),
        const Rect.fromLTWH(0, 222, 390, 64),
      );
      expect(find.text('Sheet title'), findsOneWidget);
      expect(find.text('SALA DE MUSICA'), findsOneWidget);
      expect(
        tester.getRect(find.byTooltip('Close')),
        const Rect.fromLTWH(20, 232, 44, 44),
      );
      final arrow = tester.widget<SvgPicture>(
        find.descendant(
          of: find.byTooltip('Close'),
          matching: find.byType(SvgPicture),
        ),
      );
      expect(
        arrow.bytesLoader.toString(),
        contains('assets/icons/chevron_down.svg'),
      );
    });

    testWidgets('the content starts 6 under the top bar, plus 24, with 20 at '
        'the sides', (tester) async {
      _window(tester);
      await tester.pumpWidget(_host());
      await _open(tester);

      // 222 + 64 + 6 + 24.
      expect(
        tester.getRect(find.byKey(_contentKey)),
        const Rect.fromLTWH(20, 316, 350, 100),
      );
    });

    testWidgets('a widget on the right of the top bar is shown there', (
      tester,
    ) async {
      _window(tester);
      await tester.pumpWidget(
        _host(trailing: TopBarProfileButton(onPressed: () {})),
      );
      await _open(tester);

      expect(
        tester.getRect(find.byTooltip('Profile')),
        const Rect.fromLTWH(326, 232, 44, 44),
      );
    });
  });

  group('closing', () {
    testWidgets('the arrow closes the sheet (and gives back null)', (
      tester,
    ) async {
      _window(tester);
      var closed = 0;
      String? result = 'not closed';
      await tester.pumpWidget(
        _host(
          onClosed: (value) {
            closed++;
            result = value;
          },
        ),
      );
      await _open(tester);

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      expect(find.byType(AppBottomSheet), findsNothing);
      expect(closed, 1);
      expect(result, isNull);
    });

    testWidgets('a tap on the dimmed page closes the sheet', (tester) async {
      _window(tester);
      await tester.pumpWidget(_host());
      await _open(tester);

      await tester.tapAt(const Offset(195, 60));
      await tester.pumpAndSettle();

      expect(find.byType(AppBottomSheet), findsNothing);
    });

    testWidgets('a swipe down closes the sheet', (tester) async {
      _window(tester);
      await tester.pumpWidget(_host());
      await _open(tester);

      // On the empty part of the sheet, under the content.
      await tester.drag(find.byType(AppTopBar), const Offset(0, 500));
      await tester.pumpAndSettle();

      expect(find.byType(AppBottomSheet), findsNothing);
    });

    testWidgets('with onClose the arrow calls it, and the sheet stays', (
      tester,
    ) async {
      _window(tester);
      var closes = 0;
      await tester.pumpWidget(_host(onClose: () => closes++));
      await _open(tester);

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      expect(closes, 1);
      expect(find.byType(AppBottomSheet), findsOneWidget);
    });

    testWidgets('the sheet can close with a value', (tester) async {
      _window(tester);
      String? result;
      await tester.pumpWidget(
        _host(
          child: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).pop('done'),
              child: const Text('Finish'),
            ),
          ),
          onClosed: (value) => result = value,
        ),
      );
      await _open(tester);

      await tester.tap(find.text('Finish'));
      await tester.pumpAndSettle();

      expect(result, 'done');
    });

    testWidgets('a sheet that says "do not pop" stays when the arrow or the '
        'dimmed page are used', (tester) async {
      _window(tester);
      await tester.pumpWidget(
        _host(
          child: const PopScope(canPop: false, child: SizedBox(height: 50)),
        ),
      );
      await _open(tester);

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.byType(AppBottomSheet), findsOneWidget);

      await tester.tapAt(const Offset(195, 60));
      await tester.pumpAndSettle();
      expect(find.byType(AppBottomSheet), findsOneWidget);
    });
  });

  group('the two options of the track search (3.1)', () {
    testWidgets('contentPadding changes the space around the child: 12 above '
        'it', (tester) async {
      _window(tester);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showAppBottomSheet<void>(
                  context: context,
                  builder: (context) => const AppBottomSheet(
                    title: 'Sheet title',
                    minHeight: 744,
                    contentPadding: EdgeInsets.fromLTRB(20, 12, 20, 32),
                    child: SizedBox(key: _contentKey, height: 100),
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await _open(tester);

      // 100 + 12 + 4 + 6 + 64 + 6 + 12.
      expect(tester.getTopLeft(find.byKey(_contentKey)), const Offset(20, 204));
    });

    testWidgets('without contentPadding it is still 24 above (the other '
        'sheets)', (tester) async {
      _window(tester);
      await tester.pumpWidget(_host(minHeight: 744));
      await _open(tester);

      expect(
        tester.getTopLeft(find.byKey(_contentKey)).dy,
        100 + 12 + 4 + 6 + 64 + 6 + 24,
      );
    });

    testWidgets('topGap keeps that much of the page above a tall sheet', (
      tester,
    ) async {
      _window(tester);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showAppBottomSheet<void>(
                  context: context,
                  topGap: 100,
                  builder: (context) => const AppBottomSheet(
                    title: 'Sheet title',
                    minHeight: 744,
                    child: SizedBox(height: 3000),
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await _open(tester);

      expect(
        tester.getRect(find.byType(AppBottomSheet)),
        const Rect.fromLTWH(0, 100, 390, 744),
      );
    });

    testWidgets('without topGap a tall sheet takes the screen under the status '
        'bar (as before)', (tester) async {
      _window(tester);
      await tester.pumpWidget(_host(child: const SizedBox(height: 3000)));
      await _open(tester);

      expect(tester.getRect(find.byType(AppBottomSheet)).top, 0);
    });
  });

  group('the footer (4.18)', () {
    const footerKey = Key('sheet footer');
    const footer = SizedBox(key: footerKey, height: 90);

    testWidgets(
      'a sheet with no footer has none (nothing changes for the others)',
      (tester) async {
        _window(tester);
        await tester.pumpWidget(_host());
        await _open(tester);

        expect(find.byKey(footerKey), findsNothing);
      },
    );

    testWidgets(
      'the footer is under the content, with 20 at the sides, 8 above and 32 under',
      (tester) async {
        _window(tester, height: 1200);
        await tester.pumpWidget(
          _host(footer: const Align(child: footer), minHeight: 400),
        );
        await _open(tester);

        final content = tester.getRect(find.byKey(_contentKey));
        final box = tester.getRect(find.byKey(footerKey));
        // The content has 24 above and 32 under (its padding), then the footer has 8 above.
        expect(box.top, content.bottom + 32 + 8);
        expect(box.height, 90);
        final sheet = tester.getRect(find.byType(AppBottomSheet));
        expect(sheet.bottom - box.bottom, 32 + 24);
      },
    );

    testWidgets('the footer is as wide as the sheet minus 20 on each side', (
      tester,
    ) async {
      _window(tester);
      await tester.pumpWidget(
        _host(footer: const SizedBox(key: footerKey, height: 40, width: 999)),
      );
      await _open(tester);

      // A footer that wants more than it has is held in the padding.
      final box = tester.getRect(find.byKey(footerKey));
      expect(box.left, greaterThanOrEqualTo(20));
      expect(box.right, lessThanOrEqualTo(390 - 20));
    });

    testWidgets('a long content scrolls and the footer stays where it is', (
      tester,
    ) async {
      _window(tester, height: 700);
      await tester.pumpWidget(
        _host(
          child: const SizedBox(key: _contentKey, height: 3000),
          footer: footer,
        ),
      );
      await _open(tester);
      final before = tester.getRect(find.byKey(footerKey));
      final contentBefore = tester.getRect(find.byKey(_contentKey));

      await tester.dragFrom(const Offset(195, 300), const Offset(0, -400));
      await tester.pumpAndSettle();

      expect(tester.getRect(find.byKey(footerKey)), before);
      expect(before.bottom, lessThanOrEqualTo(700));
      expect(
        tester.getRect(find.byKey(_contentKey)).top,
        lessThan(contentBefore.top - 300),
      );
    });

    testWidgets('the footerPadding can be changed', (tester) async {
      _window(tester);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: const Scaffold(
            body: AppBottomSheet(
              title: 'T',
              minHeight: 300,
              footerPadding: EdgeInsets.fromLTRB(40, 3, 40, 5),
              footer: SizedBox(key: footerKey, height: 10),
              child: SizedBox(key: _contentKey, height: 10),
            ),
          ),
        ),
      );

      final box = tester.getRect(find.byKey(footerKey));
      expect(box.left, 40);
      expect(box.right, 390 - 40);
      final content = tester.getRect(find.byKey(_contentKey));
      expect(box.top, content.bottom + 32 + 3);
    });
  });

  testWidgets('by default the footer has 20 on each side', (tester) async {
    _window(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: const Scaffold(
          body: AppBottomSheet(
            title: 'T',
            minHeight: 300,
            footer: SizedBox(key: Key('wide footer'), height: 10, width: 999),
            child: SizedBox(height: 10),
          ),
        ),
      ),
    );

    final box = tester.getRect(find.byKey(const Key('wide footer')));
    expect(box.left, 20);
    expect(box.right, 390 - 20);
  });
}
