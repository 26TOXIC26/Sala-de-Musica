import 'package:app/app/theme/app_layout.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/app_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// How a sheet is shown on each size of window (bonus VI.1): the bottom sheet of
// Figma on a phone and on a tablet held upright, a low sheet that scrolls as a
// whole on a phone held sideways, and a window in the middle on a computer.

/// A page with a button that opens a sheet with a field, a footer and a text.
/// The value the sheet closed with is written in [results].
Future<void> _page(
  WidgetTester tester,
  Size window, {
  List<Object?>? results,
  double? topGap,
}) async {
  tester.view.physicalSize = window;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () async {
                final value = await showAppBottomSheet<String>(
                  context: context,
                  topGap: topGap,
                  builder: (context) => AppBottomSheet(
                    title: 'New playlist',
                    minHeight: 744,
                    footer: TextButton(
                      onPressed: () => Navigator.of(context).pop('made'),
                      child: const Text('Create'),
                    ),
                    child: const Column(
                      children: [
                        TextField(key: Key('name')),
                        SizedBox(height: 200, child: Text('Some text')),
                      ],
                    ),
                  ),
                );
                results?.add(value);
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

Finder get _handle => find.byWidgetPredicate(
  (w) => w is SizedBox && w.width == 40 && w.height == 4,
);

String? _closeIcon(WidgetTester tester) {
  final icon = tester.widget<SvgPicture>(
    find.descendant(
      of: find.byTooltip('Close'),
      matching: find.byType(SvgPicture),
    ),
  );
  return (icon.bytesLoader as SvgAssetLoader).assetName;
}

void main() {
  setUpAll(loadAppFonts);

  group('SheetLook.forWindow', () {
    test('a phone: the bottom sheet, whatever its height', () {
      for (final size in const [
        Size(390, 844),
        Size(390, 420),
        Size(320, 568),
        Size(599, 300),
      ]) {
        expect(
          SheetLook.forWindow(size),
          SheetLook.bottomSheet,
          reason: '$size',
        );
      }
    });

    test('a tablet held upright: the bottom sheet', () {
      expect(SheetLook.forWindow(const Size(768, 1024)), SheetLook.bottomSheet);
      expect(SheetLook.forWindow(const Size(600, 900)), SheetLook.bottomSheet);
    });

    test('wide but low (a phone held sideways): the low sheet', () {
      for (final size in const [
        Size(844, 390),
        Size(640, 360),
        Size(932, 430),
        Size(1400, 470),
      ]) {
        expect(
          SheetLook.forWindow(size),
          SheetLook.lowBottomSheet,
          reason: '$size',
        );
      }
    });

    test('a big tablet or a computer: the dialog', () {
      for (final size in const [
        Size(1024, 768),
        Size(840, 600),
        Size(1440, 900),
        Size(1920, 1080),
      ]) {
        expect(SheetLook.forWindow(size), SheetLook.dialog, reason: '$size');
      }
    });
  });

  group('a phone', () {
    testWidgets('the bottom sheet of Figma: the handle, the down arrow, the '
        'whole width', (tester) async {
      await _page(tester, const Size(390, 844));

      expect(find.byType(Dialog), findsNothing);
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(_handle, findsOneWidget);
      expect(_closeIcon(tester), 'assets/icons/chevron_down.svg');
      expect(tester.getSize(find.byType(AppBottomSheet)).width, 390);
    });
  });

  group('a tablet held upright (768 x 1024)', () {
    testWidgets('the same bottom sheet, 600 wide in the middle', (
      tester,
    ) async {
      await _page(tester, const Size(768, 1024));

      expect(find.byType(BottomSheet), findsOneWidget);
      expect(_handle, findsOneWidget);
      final sheet = tester.getRect(find.byType(AppBottomSheet));
      expect(sheet.width, AppLayout.sheetMaxWidth);
      expect(sheet.center.dx, 384);
    });

    testWidgets('a sheet with a top gap is 600 wide too', (tester) async {
      await _page(tester, const Size(768, 1024), topGap: 100);

      expect(
        tester.getSize(find.byType(AppBottomSheet)).width,
        AppLayout.sheetMaxWidth,
      );
    });
  });

  group('a computer (1440 x 900)', () {
    testWidgets('a window in the middle: no handle, a cross, at most 560 wide, '
        'as high as its content', (tester) async {
      await _page(tester, const Size(1440, 900));

      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(Dialog), findsOneWidget);
      expect(_handle, findsNothing);
      expect(_closeIcon(tester), 'assets/icons/x_16.svg');
      final box = tester.getRect(find.byType(AppBottomSheet));
      expect(box.width, AppLayout.dialogMaxWidth);
      expect(box.center.dx, 720);
      expect(box.center.dy, closeTo(450, 1));
      expect(box.height, lessThan(744), reason: 'no minimum of a phone sheet');
    });

    testWidgets('the room under the footer button is 24, not the 56 of a phone '
        'sheet plus the dialog (no home line there)', (tester) async {
      await _page(tester, const Size(1440, 900));

      final sheet = tester.getRect(find.byType(AppBottomSheet));
      final button = tester.getRect(find.widgetWithText(TextButton, 'Create'));
      expect(sheet.bottom - button.bottom, 24);
    });

    testWidgets('it gives back what it closed with, like the sheet', (
      tester,
    ) async {
      final results = <Object?>[];
      await _page(tester, const Size(1440, 900), results: results);

      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();

      expect(results, ['made']);
      expect(find.byType(Dialog), findsNothing);
    });

    testWidgets('the cross closes it with nothing', (tester) async {
      final results = <Object?>[];
      await _page(tester, const Size(1440, 900), results: results);

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      expect(results, [null]);
    });

    testWidgets('a tap on the dimmed page closes it too', (tester) async {
      final results = <Object?>[];
      await _page(tester, const Size(1440, 900), results: results);

      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();

      expect(results, [null]);
    });
  });

  group('a phone held sideways (844 x 390)', () {
    testWidgets('no handle, the down arrow, and the top bar scrolls with the '
        'content', (tester) async {
      await _page(tester, const Size(844, 390));

      expect(find.byType(BottomSheet), findsOneWidget);
      expect(_handle, findsNothing);
      expect(_closeIcon(tester), 'assets/icons/chevron_down.svg');
      final scroll = find.descendant(
        of: find.byType(AppBottomSheet),
        matching: find.byType(SingleChildScrollView),
      );
      expect(scroll, findsOneWidget);
      expect(
        find.descendant(of: scroll, matching: find.byTooltip('Close')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: scroll, matching: find.text('Create')),
        findsOneWidget,
        reason: 'the footer scrolls too',
      );
    });

    testWidgets('the keyboard open: nothing overflows, and the field can be '
        'reached', (tester) async {
      await _page(tester, const Size(844, 390));

      tester.view.viewInsets = const FakeViewPadding(bottom: 200);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byKey(const Key('name')));
      expect(find.byKey(const Key('name')).hitTestable(), findsOneWidget);
    });

    testWidgets('a top gap is dropped: the low window needs all its height', (
      tester,
    ) async {
      await _page(tester, const Size(844, 390), topGap: 100);

      expect(tester.takeException(), isNull);
      expect(tester.getTopLeft(find.byType(BottomSheet)).dy, lessThan(100));
    });
  });
}
