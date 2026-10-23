import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/app_tab_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The numbers come from the Tabs component of Figma (`17:48989`): 350 wide, 30
// high, 4 tabs spread over the row (59, 65, 27 and 67 wide for *Friends 12*,
// *Requests 2*, *Sent* and *Find people*), the open one cyan with a line of 2.

const _labels = ['Friends 12', 'Requests 2', 'Sent', 'Find people'];

Widget _page({
  int selected = 0,
  ValueChanged<int>? onSelected,
  List<String> labels = _labels,
}) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 350,
          child: AppTabBar(
            labels: labels,
            selectedIndex: selected,
            onSelected: onSelected,
          ),
        ),
      ),
    ),
  );
}

Rect _tab(WidgetTester tester, String label) {
  return tester.getRect(
    find.ancestor(of: find.text(label), matching: find.byType(SizedBox)).first,
  );
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('the row is 30 high, and the tabs are spread over it', (
    tester,
  ) async {
    await tester.pumpWidget(_page());

    expect(tester.getSize(find.byType(AppTabBar)), const Size(350, 30));
    final expected = {
      'Friends 12': (0.0, 59.0),
      'Requests 2': (103.0, 65.0),
      'Sent': (212.0, 27.0),
      'Find people': (283.0, 67.0),
    };
    for (final entry in expected.entries) {
      final box = _tab(tester, entry.key);
      // Within 1.5 pixels: Figma measures a text a little wider than Flutter
      // does ("Requests 2" is 65 there and 63.8 here).
      expect(box.left, closeTo(entry.value.$1, 1.5), reason: entry.key);
      expect(box.width, closeTo(entry.value.$2, 1.5), reason: entry.key);
      expect(box.height, 30, reason: entry.key);
      expect(box.top, 0, reason: entry.key);
    }
    // The last tab ends at the right edge.
    expect(_tab(tester, 'Find people').right, closeTo(350, 0.01));
  });

  testWidgets('the label is Inter Medium 12 with a line of 20, at the top of '
      'the tab', (tester) async {
    await tester.pumpWidget(_page());

    final label = tester.getRect(find.text('Requests 2'));
    expect(label.top, 0);
    expect(label.height, 20);
    final style = tester.widget<Text>(find.text('Requests 2')).style!;
    expect(style.fontSize, 12);
    expect(style.fontWeight, FontWeight.w500);
    expect(style.height, closeTo(20 / 12, 0.001));
  });

  testWidgets('the open tab is cyan with a line of 2 at its bottom, inside '
      'its 30', (tester) async {
    await tester.pumpWidget(_page(selected: 2));

    expect(
      tester.widget<Text>(find.text('Sent')).style!.color,
      AppColors.accentCyan,
    );
    final box = tester.widget<DecoratedBox>(
      find
          .ancestor(of: find.text('Sent'), matching: find.byType(DecoratedBox))
          .first,
    );
    final border = (box.decoration as BoxDecoration).border! as Border;
    expect(border.bottom.color, AppColors.accentCyan);
    expect(border.bottom.width, 2);
    expect(border.top, BorderSide.none);
    expect(_tab(tester, 'Sent').height, 30);
  });

  testWidgets('the other tabs are soft grey with no line', (tester) async {
    await tester.pumpWidget(_page(selected: 2));

    for (final label in ['Friends 12', 'Requests 2', 'Find people']) {
      expect(
        tester.widget<Text>(find.text(label)).style!.color,
        AppColors.textSoft,
        reason: label,
      );
      final box = tester.widget<DecoratedBox>(
        find
            .ancestor(of: find.text(label), matching: find.byType(DecoratedBox))
            .first,
      );
      expect((box.decoration as BoxDecoration).border, isNull, reason: label);
    }
  });

  testWidgets('a tap on a tab gives its number', (tester) async {
    final taps = <int>[];
    await tester.pumpWidget(_page(onSelected: taps.add));

    await tester.tap(find.text('Sent'));
    await tester.tap(find.text('Friends 12'));
    await tester.tap(find.text('Find people'));

    expect(taps, [2, 0, 3]);
  });

  testWidgets('without onSelected a tap does nothing and the pointer is a '
      'plain one', (tester) async {
    await tester.pumpWidget(_page());

    await tester.tap(find.text('Sent'));
    await tester.pump();

    expect(
      find.descendant(
        of: find.byType(AppTabBar),
        matching: find.byType(GestureDetector),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: find.byType(AppTabBar),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is MouseRegion &&
              widget.cursor == SystemMouseCursors.click,
        ),
      ),
      findsNothing,
    );
  });

  testWidgets('with onSelected the pointer is a hand', (tester) async {
    await tester.pumpWidget(_page(onSelected: (_) {}));

    expect(
      find.descendant(
        of: find.byType(AppTabBar),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is MouseRegion &&
              widget.cursor == SystemMouseCursors.click,
        ),
      ),
      findsNWidgets(4),
    );
  });

  testWidgets('a screen reader finds 4 buttons, and says which one is open', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_page(selected: 1, onSelected: (_) {}));

    expect(
      tester.getSemantics(find.text('Requests 2')),
      isSemantics(
        label: 'Requests 2',
        isButton: true,
        isSelected: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(find.text('Sent')),
      isSemantics(
        label: 'Sent',
        isButton: true,
        hasSelectedState: true,
        isSelected: false,
        hasTapAction: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('a tab without a tap has no tap action for a screen reader', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_page());

    expect(
      tester.getSemantics(find.text('Sent')),
      isNot(isSemantics(hasTapAction: true)),
    );
    handle.dispose();
  });

  testWidgets('another number of tabs is spread the same way', (tester) async {
    await tester.pumpWidget(_page(labels: const ['One', 'Two']));

    expect(_tab(tester, 'One').left, 0);
    expect(_tab(tester, 'Two').right, closeTo(350, 0.01));
  });
}
