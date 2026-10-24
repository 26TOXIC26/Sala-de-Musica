import 'dart:async';

import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/data/friendship.dart';
import 'package:app/data/person.dart';
import 'package:app/features/friends/request_card.dart';
import 'package:app/features/friends/requests_view.dart';
import 'package:app/shared/widgets/app_tab_bar.dart';
import 'package:app/shared/widgets/small_pill_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The tab Requests (mini phase 2.13). The numbers come from the Figma frame "Music
// Room — Friends requests" (`17:49050`), 390 wide: the view starts at (20, 84).

final _now = DateTime.utc(2026, 10, 23, 12);

Friendship _request(
  String id,
  String name, {
  Duration age = const Duration(hours: 2),
}) {
  return Friendship(
    id: id,
    person: Person(id: 'u-$id', name: name),
    status: FriendshipStatus.pending,
    iAmSender: false,
    createdAt: _now.subtract(age),
  );
}

Future<void> _open(
  WidgetTester tester, {
  List<Friendship>? requests,
  Future<void> Function(Friendship)? onAccept,
  Future<void> Function(Friendship)? onReject,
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
          child: RequestsView(
            requests:
                requests ??
                [_request('a', 'Elena Rostova'), _request('b', 'Marcus')],
            friendsCount: 12,
            onAccept: onAccept ?? (_) async {},
            onReject: onReject ?? (_) async {},
            onTabSelected: onTabSelected,
            onOpenPerson: onOpenPerson,
            now: _now,
          ),
        ),
      ),
    ),
  );
}

Finder get _snack => find.byType(SnackBar);

void main() {
  setUpAll(loadAppFonts);

  group('the places (Figma 17:49050)', () {
    testWidgets('the tabs: Requests is the open one, with its number', (
      tester,
    ) async {
      await _open(tester);

      expect(
        tester.getRect(find.byType(AppTabBar)),
        const Rect.fromLTWH(20, 84, 350, 30),
      );
      final bar = tester.widget<AppTabBar>(find.byType(AppTabBar));
      expect(bar.labels, ['Friends 12', 'Requests 2', 'Sent', 'Find people']);
      expect(bar.selectedIndex, 1);
      expect(
        tester.widget<Text>(find.text('Requests 2')).style!.color,
        AppColors.accentCyan,
      );
    });

    testWidgets('the line "2 people want to be your friend." is 24 under the '
        'tabs: Body/14, soft', (tester) async {
      await _open(tester);

      final copy = tester.getRect(
        find.text('2 people want to be your friend.'),
      );
      expect(copy.topLeft, const Offset(20, 138));
      expect(copy.height, 22);
      final style = tester
          .widget<Text>(find.text('2 people want to be your friend.'))
          .style!;
      expect(style.fontSize, 14);
      expect(style.color, AppColors.textSoft);
    });

    testWidgets('the cards are 350 x 124, 24 under the line, 12 apart', (
      tester,
    ) async {
      await _open(tester);

      final cards = find.byType(RequestCard);
      expect(cards, findsNWidgets(2));
      expect(
        tester.getRect(cards.at(0)),
        const Rect.fromLTWH(20, 184, 350, 124),
      );
      expect(
        tester.getRect(cards.at(1)),
        const Rect.fromLTWH(20, 320, 350, 124),
      );
    });

    testWidgets('the name and "2h ago" are in the card, and the buttons 16 '
        'under the person: Accept then Reject, 8 apart', (tester) async {
      await _open(tester);

      expect(find.text('Elena Rostova'), findsOneWidget);
      expect(find.text('2h ago'), findsNWidgets(2));
      final accept = tester.getRect(
        find.widgetWithText(SmallPillButton, 'Accept').first,
      );
      final reject = tester.getRect(
        find.widgetWithText(SmallPillButton, 'Reject').first,
      );
      expect(accept.top, 260);
      expect(accept.left, 36);
      expect(accept.width, closeTo(66, 1.5));
      expect(reject.left, closeTo(accept.right + 8, 0.01));
      expect(reject.width, closeTo(60, 1.5));
      expect(
        tester
            .widget<SmallPillButton>(
              find.widgetWithText(SmallPillButton, 'Accept').first,
            )
            .kind,
        SmallPillKind.primary,
      );
      expect(
        tester
            .widget<SmallPillButton>(
              find.widgetWithText(SmallPillButton, 'Reject').first,
            )
            .kind,
        SmallPillKind.chip,
      );
    });
  });

  group('the line over the cards', () {
    testWidgets('one request: "1 person wants to be your friend."', (
      tester,
    ) async {
      await _open(tester, requests: [_request('a', 'Marcus')]);

      expect(find.text('1 person wants to be your friend.'), findsOneWidget);
      expect(find.text('Requests 1'), findsOneWidget);
    });

    testWidgets('no request: a short line, no card, and the tab has no '
        'number', (tester) async {
      await _open(tester, requests: const []);

      expect(find.text('You have no friend requests.'), findsOneWidget);
      expect(find.byType(RequestCard), findsNothing);
      expect(find.text('Requests'), findsOneWidget);
    });
  });

  group('the answers', () {
    testWidgets('Accept gives the request to onAccept, Reject to onReject', (
      tester,
    ) async {
      final accepted = <String>[];
      final rejected = <String>[];
      await _open(
        tester,
        onAccept: (request) async => accepted.add(request.id),
        onReject: (request) async => rejected.add(request.id),
      );

      await tester.tap(find.widgetWithText(SmallPillButton, 'Accept').last);
      await tester.pump();
      await tester.tap(find.widgetWithText(SmallPillButton, 'Reject').first);
      await tester.pump();

      expect(accepted, ['b']);
      expect(rejected, ['a']);
    });

    testWidgets('while it waits both buttons of that card are pale and the '
        'other card is not', (tester) async {
      final answer = Completer<void>();
      await _open(tester, onAccept: (_) => answer.future);

      await tester.tap(find.widgetWithText(SmallPillButton, 'Accept').first);
      await tester.pump();

      SmallPillButton button(String label, int index) =>
          tester.widget(find.widgetWithText(SmallPillButton, label).at(index));
      expect(button('Accept', 0).onPressed, isNull);
      expect(button('Reject', 0).onPressed, isNull);
      expect(button('Accept', 1).onPressed, isNotNull);
      expect(button('Reject', 1).onPressed, isNotNull);

      answer.complete();
      await tester.pump();
      expect(button('Accept', 0).onPressed, isNotNull);
    });

    testWidgets('a second tap while it waits sends nothing more', (
      tester,
    ) async {
      final answer = Completer<void>();
      var sent = 0;
      await _open(
        tester,
        onAccept: (_) {
          sent++;
          return answer.future;
        },
      );

      await tester.tap(find.widgetWithText(SmallPillButton, 'Accept').first);
      await tester.tap(find.widgetWithText(SmallPillButton, 'Accept').first);
      await tester.pump();

      expect(sent, 1);
      answer.complete();
      await tester.pump();
    });

    testWidgets('a problem is told in a snack bar with the sentence of the '
        'app, and the buttons come back', (tester) async {
      await _open(tester, onAccept: (_) => throw Exception('boom'));

      await tester.tap(find.widgetWithText(SmallPillButton, 'Accept').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(_snack, findsOneWidget);
      expect(find.text('Something went wrong. Try again.'), findsOneWidget);
      expect(
        tester
            .widget<SmallPillButton>(
              find.widgetWithText(SmallPillButton, 'Accept').first,
            )
            .onPressed,
        isNotNull,
      );
    });

    testWidgets('no snack bar when it works', (tester) async {
      await _open(tester);

      await tester.tap(find.widgetWithText(SmallPillButton, 'Accept').first);
      await tester.pump(const Duration(milliseconds: 100));

      expect(_snack, findsNothing);
    });
  });

  testWidgets('a tap on another tab gives its number', (tester) async {
    final taps = <int>[];
    await _open(tester, onTabSelected: taps.add);

    await tester.tap(find.text('Sent'));
    await tester.tap(find.text('Friends 12'));

    expect(taps, [2, 0]);
  });

  testWidgets('a request with no date has an empty small line', (tester) async {
    final request = Friendship(
      id: 'a',
      person: const Person(id: 'u', name: 'Marcus'),
      status: FriendshipStatus.pending,
      iAmSender: false,
    );
    await _open(tester, requests: [request]);

    expect(find.text('2h ago'), findsNothing);
    expect(find.text('Marcus'), findsOneWidget);
  });

  group('a tap on a card (it opens the profile of the person)', () {
    testWidgets('calls onOpenPerson with that person, and the buttons keep '
        'their own taps', (tester) async {
      final opened = <Person>[];
      var accepted = 0;
      await _open(
        tester,
        onOpenPerson: opened.add,
        onAccept: (_) async => accepted++,
      );

      await tester.tap(find.text('Marcus'));
      await tester.pump();
      expect(opened.map((person) => person.name), ['Marcus']);

      await tester.tap(find.text('Accept').first);
      await tester.pump();
      expect(accepted, 1);
      expect(opened, hasLength(1));
    });
  });
}
