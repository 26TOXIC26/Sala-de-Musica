import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/friends/friends_tabs.dart';
import 'package:app/shared/widgets/app_tab_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

Widget _page(FriendsTabs tabs) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(body: SizedBox(width: 350, child: tabs)),
  );
}

List<String> _labels(WidgetTester tester) =>
    tester.widget<AppTabBar>(find.byType(AppTabBar)).labels;

void main() {
  setUpAll(loadAppFonts);

  testWidgets('the 4 tabs: Friends with its number, Requests, Sent, Find '
      'people', (tester) async {
    await tester.pumpWidget(
      _page(const FriendsTabs(selected: 0, friendsCount: 12, requestsCount: 2)),
    );

    expect(_labels(tester), [
      'Friends 12',
      'Requests 2',
      'Sent',
      'Find people',
    ]);
  });

  testWidgets('no request, or no number: Requests has no number', (
    tester,
  ) async {
    await tester.pumpWidget(
      _page(const FriendsTabs(selected: 0, friendsCount: 1, requestsCount: 0)),
    );
    expect(_labels(tester)[1], 'Requests');

    await tester.pumpWidget(
      _page(const FriendsTabs(selected: 0, friendsCount: 1)),
    );
    expect(_labels(tester)[1], 'Requests');
  });

  testWidgets('the open tab is the one that is asked for', (tester) async {
    for (final index in [0, 1, 2, 3]) {
      await tester.pumpWidget(
        _page(FriendsTabs(selected: index, friendsCount: 0)),
      );
      expect(
        tester.widget<AppTabBar>(find.byType(AppTabBar)).selectedIndex,
        index,
      );
    }
  });

  testWidgets('a tap on a tab gives its number', (tester) async {
    final taps = <int>[];
    await tester.pumpWidget(
      _page(FriendsTabs(selected: 0, friendsCount: 3, onSelected: taps.add)),
    );

    await tester.tap(find.text('Sent'));
    await tester.tap(find.text('Requests'));

    expect(taps, [2, 1]);
  });
}
