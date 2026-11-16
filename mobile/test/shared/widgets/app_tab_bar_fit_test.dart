import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/app_tab_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// A narrow screen with big text (bonus VI.1): the labels of the tabs do not fit in
// the row, so the row is scaled down instead of overflowing.

const _labels = ['Friends 12', 'Requests 2', 'Sent', 'Find people'];

Widget _page({required double width, required double textScale}) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
      child: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: width,
            child: const AppTabBar(
              labels: _labels,
              selectedIndex: 0,
              onSelected: _ignore,
            ),
          ),
        ),
      ),
    ),
  );
}

void _ignore(int index) {}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('at 320 wide with the text at 150% the tabs fit, scaled down', (
    tester,
  ) async {
    await tester.pumpWidget(_page(width: 320, textScale: 1.5));

    expect(tester.takeException(), isNull);
    final row = tester.getRect(find.byType(AppTabBar));
    expect(row.width, 320);
    // The first label starts at the left edge and the last one stays inside.
    expect(tester.getRect(find.text('Friends 12')).left, 0);
    expect(
      tester.getRect(find.text('Find people')).right,
      lessThanOrEqualTo(320),
    );
  });

  testWidgets('at 320 wide with the normal text nothing is scaled', (
    tester,
  ) async {
    await tester.pumpWidget(_page(width: 320, textScale: 1));

    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(AppTabBar)), const Size(320, 30));
    expect(tester.getRect(find.text('Find people')).right, closeTo(320, 0.01));
  });

  testWidgets('a tap still reaches a tab of the scaled row', (tester) async {
    await tester.pumpWidget(_page(width: 320, textScale: 1.5));

    await tester.tap(find.text('Find people'));
    await tester.pump();

    expect(tester.takeException(), isNull);
  });
}
