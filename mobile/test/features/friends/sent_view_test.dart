import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/data/friendship.dart';
import 'package:app/data/person.dart';
import 'package:app/features/friends/request_card.dart';
import 'package:app/features/friends/sent_view.dart';
import 'package:app/shared/widgets/app_tab_bar.dart';
import 'package:app/shared/widgets/small_pill_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The tab Sent (mini phase 2.13): the look of the tab Requests, without buttons.

final _now = DateTime.utc(2026, 10, 23, 12);

Friendship _sent(String id, String name, {DateTime? createdAt}) {
  return Friendship(
    id: id,
    person: Person(id: 'u-$id', name: name),
    status: FriendshipStatus.pending,
    iAmSender: true,
    createdAt: createdAt,
  );
}

Future<void> _open(
  WidgetTester tester, {
  List<Friendship>? sent,
  int? requestsCount = 2,
  ValueChanged<int>? onTabSelected,
  ValueChanged<Person>? onOpenPerson,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 84, 20, 32),
          child: SentView(
            sent:
                sent ??
                [
                  _sent(
                    'a',
                    'Gus',
                    createdAt: _now.subtract(const Duration(hours: 3)),
                  ),
                  _sent(
                    'b',
                    'Finn',
                    createdAt: _now.subtract(const Duration(days: 2)),
                  ),
                ],
            friendsCount: 5,
            requestsCount: requestsCount,
            onTabSelected: onTabSelected,
            onOpenPerson: onOpenPerson,
            now: _now,
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('the tabs: Sent is the open one', (tester) async {
    await _open(tester);

    final bar = tester.widget<AppTabBar>(find.byType(AppTabBar));
    expect(bar.labels, ['Friends 5', 'Requests 2', 'Sent', 'Find people']);
    expect(bar.selectedIndex, 2);
    expect(
      tester.widget<Text>(find.text('Sent')).style!.color,
      AppColors.accentCyan,
    );
  });

  testWidgets('the line says how many people have not answered', (
    tester,
  ) async {
    await _open(tester);
    expect(find.text('2 people have not answered yet.'), findsOneWidget);

    await _open(tester, sent: [_sent('a', 'Gus')]);
    expect(find.text('1 person has not answered yet.'), findsOneWidget);
  });

  testWidgets('the cards are the cards of Requests with no buttons: 350 x 76, '
      '12 apart, 24 under the line', (tester) async {
    await _open(tester);

    final cards = find.byType(RequestCard);
    expect(tester.getRect(cards.at(0)), const Rect.fromLTWH(20, 184, 350, 76));
    expect(tester.getRect(cards.at(1)), const Rect.fromLTWH(20, 272, 350, 76));
    expect(find.byType(SmallPillButton), findsNothing);
  });

  testWidgets('the small line says "Sent" and how long ago, and just "Sent" '
      'when the date is not known', (tester) async {
    await _open(
      tester,
      sent: [
        _sent('a', 'Gus', createdAt: _now.subtract(const Duration(hours: 3))),
        _sent('b', 'Finn'),
      ],
    );

    expect(find.text('Sent 3h ago'), findsOneWidget);
    expect(find.text('Sent'), findsNWidgets(2)); // the tab and the line of Finn
  });

  testWidgets('nobody waits: a short line and no card', (tester) async {
    await _open(tester, sent: const []);

    expect(
      find.text('You have no request that waits for an answer.'),
      findsOneWidget,
    );
    expect(find.byType(RequestCard), findsNothing);
  });

  testWidgets('a tap on another tab gives its number', (tester) async {
    final taps = <int>[];
    await _open(tester, onTabSelected: taps.add);

    await tester.tap(find.text('Requests 2'));

    expect(taps, [1]);
  });

  testWidgets('a tap on a card opens the profile of that person', (
    tester,
  ) async {
    final opened = <Person>[];
    await _open(tester, onOpenPerson: opened.add);

    await tester.tap(find.text('Finn'));
    await tester.pump();

    expect(opened.map((person) => person.name), ['Finn']);
  });
}
