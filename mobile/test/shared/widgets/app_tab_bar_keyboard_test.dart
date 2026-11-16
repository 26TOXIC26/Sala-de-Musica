import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/app_tab_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The tabs on a computer (bonus VI.1): the Tab key goes from tab to tab, Enter opens
// the one that is chosen, and a cyan ring shows it while the keyboard is used.

Widget _page({ValueChanged<int>? onSelected}) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 350,
          child: AppTabBar(
            labels: const ['Friends 12', 'Requests 2', 'Sent', 'Find people'],
            selectedIndex: 0,
            onSelected: onSelected,
          ),
        ),
      ),
    ),
  );
}

/// The rings of the keyboard drawn over the tabs.
Finder get _rings => find.byWidgetPredicate(
  (widget) =>
      widget is DecoratedBox &&
      widget.decoration is BoxDecoration &&
      (widget.decoration as BoxDecoration).border ==
          Border.all(color: AppColors.actionPrimary, width: 2),
);

void main() {
  setUpAll(loadAppFonts);

  testWidgets('Tab, Tab, Enter opens the second tab; Space the third', (
    tester,
  ) async {
    final taps = <int>[];
    await tester.pumpWidget(_page(onSelected: taps.add));

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();

    expect(taps, [1, 2]);
  });

  testWidgets('the chosen tab has the ring only while the keyboard is used', (
    tester,
  ) async {
    await tester.pumpWidget(_page(onSelected: (_) {}));
    expect(_rings, findsNothing);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();

    expect(_rings, findsOneWidget);
    expect(
      tester.getRect(_rings),
      tester.getRect(
        find
            .ancestor(
              of: find.text('Friends 12'),
              matching: find.byType(SizedBox),
            )
            .first,
      ),
    );
  });

  testWidgets('without onSelected the keyboard does not stop on the tabs', (
    tester,
  ) async {
    await tester.pumpWidget(_page());

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();

    expect(_rings, findsNothing);
  });
}
