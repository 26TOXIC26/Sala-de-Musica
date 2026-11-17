import 'package:app/features/events/room_access_switch.dart';
import 'package:app/features/events/room_radius_box.dart';
import 'package:app/features/events/room_rule_card.dart';
import 'package:app/features/events/voting_rule.dart';
import 'package:app/features/events/voting_rules_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The third block of the Create Room form (mini phase 4.9). The numbers come from the
// Figma frame "Music Room — Create Room" (`1:1098`), block `1:1227`: a heading of 24,
// 16, the switch of 48, 16, the three rules 10 apart.

class _Calls {
  final publics = <bool>[];
  final rules = <VotingRule>[];
  final radii = <double>[];
}

Widget _section({
  bool isPublic = true,
  VotingRule rule = VotingRule.everyone,
  double radius = 50,
  String window = '8:00 PM – 1:00 AM',
  _Calls? calls,
}) {
  final seen = calls ?? _Calls();
  return VotingRulesSection(
    isPublic: isPublic,
    onPublicChanged: seen.publics.add,
    rule: rule,
    onRuleChanged: seen.rules.add,
    radiusMeters: radius,
    onRadiusChanged: seen.radii.add,
    window: window,
  );
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('the heading is 24 high, with the word Core Architecture on the '
      'right', (tester) async {
    await tester.pumpWidget(cardPage(_section()));

    final title = tester.getRect(find.text('Democratic Voting Rules'));
    expect(title.top, 0);
    expect(title.height, 24);
    expect(tester.getRect(find.text('Core Architecture')).right, 350);
    expect(iconNamed('ballot_16.svg'), findsOneWidget);
    expectSize(tester, iconNamed('ballot_16.svg'), 15, 16.23);
  });

  testWidgets('the switch is 16 under the heading: 350 x 48 at y 40', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(_section()));

    expect(
      tester.getRect(find.byType(RoomAccessSwitch)),
      const Rect.fromLTWH(0, 40, 350, 48),
    );
  });

  testWidgets('the three rules are 16 under the switch and 10 apart, in the '
      'order of Figma', (tester) async {
    await tester.pumpWidget(cardPage(_section()));

    final cards = find.byType(RoomRuleCard);
    expect(cards, findsNWidgets(3));
    expect(
      [for (final card in tester.widgetList<RoomRuleCard>(cards)) card.title],
      ['Everyone in Room', 'Invited Circle Only', 'Location + Time Restricted'],
    );
    expect(tester.getRect(cards.at(0)).top, 40 + 48 + 16);
    for (var i = 1; i < 3; i++) {
      expect(
        tester.getRect(cards.at(i)).top -
            tester.getRect(cards.at(i - 1)).bottom,
        10,
      );
    }
  });

  testWidgets('the rules get their small words and lines from the enum', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(_section()));

    final cards = tester
        .widgetList<RoomRuleCard>(find.byType(RoomRuleCard))
        .toList();
    for (var i = 0; i < 3; i++) {
      expect(cards[i].tag, VotingRule.values[i].tag);
      expect(cards[i].description, VotingRule.values[i].description);
    }
    expect(find.text('IoT Active'), findsNothing);
    expect(find.textContaining('Hardware'), findsNothing);
  });

  testWidgets('only the rule that is chosen is selected', (tester) async {
    for (final rule in VotingRule.values) {
      await tester.pumpWidget(cardPage(_section(rule: rule)));

      final selected = [
        for (final card in tester.widgetList<RoomRuleCard>(
          find.byType(RoomRuleCard),
        ))
          card.selected,
      ];
      expect(selected, [for (final other in VotingRule.values) other == rule]);
    }
  });

  testWidgets('the box of the radius shows only for Location + Time', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(_section(rule: VotingRule.everyone)));
    expect(find.byType(RoomRadiusBox), findsNothing);

    await tester.pumpWidget(cardPage(_section(rule: VotingRule.invitedOnly)));
    expect(find.byType(RoomRadiusBox), findsNothing);

    await tester.pumpWidget(
      cardPage(_section(rule: VotingRule.locationAndTime)),
    );
    expect(find.byType(RoomRadiusBox), findsOneWidget);
  });

  testWidgets(
    'the box gets the radius and the window, 12 under the line of the '
    'rule',
    (tester) async {
      await tester.pumpWidget(
        cardPage(
          _section(
            rule: VotingRule.locationAndTime,
            radius: 70,
            window: '9:00 PM – 2:00 AM',
          ),
        ),
      );

      expect(find.text('70 meters'), findsOneWidget);
      expect(find.text('9:00 PM – 2:00 AM'), findsOneWidget);
      final line = tester.getRect(
        find.text(VotingRule.locationAndTime.description),
      );
      expect(tester.getRect(find.byType(RoomRadiusBox)).top - line.bottom, 12);
    },
  );

  testWidgets('a tap on Private calls onPublicChanged with false', (
    tester,
  ) async {
    final calls = _Calls();
    await tester.pumpWidget(cardPage(_section(calls: calls)));

    await tester.tap(find.text('Private (Invite)'));

    expect(calls.publics, [false]);
  });

  testWidgets('a private room has no rules to choose: the heading, the switch '
      'and one sentence', (tester) async {
    await tester.pumpWidget(
      cardPage(_section(isPublic: false, rule: VotingRule.locationAndTime)),
    );

    expect(find.byType(RoomRuleCard), findsNothing);
    expect(find.byType(RoomRadiusBox), findsNothing);
    expect(find.text('Democratic Voting Rules'), findsOneWidget);
    expect(find.byType(RoomAccessSwitch), findsOneWidget);
    final sentence = find.text(privateRoomVotingText);
    expect(sentence, findsOneWidget);
    expect(
      privateRoomVotingText,
      'Everyone in the room can vote on upcoming tracks, with no exception.',
    );
    // 16 under the switch, and 4 in from the sides.
    final rect = tester.getRect(sentence);
    expect(rect.top, 40 + 48 + 16);
    expect(rect.left, 4);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a public room has the three rules and not the sentence', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(_section()));

    expect(find.byType(RoomRuleCard), findsNWidgets(3));
    expect(find.text(privateRoomVotingText), findsNothing);
  });

  testWidgets('in a private room the switch still goes back to Public', (
    tester,
  ) async {
    final calls = _Calls();
    await tester.pumpWidget(cardPage(_section(isPublic: false, calls: calls)));

    await tester.tap(find.text('Public (Nearby)'));

    expect(calls.publics, [true]);
  });

  testWidgets('a tap on a rule calls onRuleChanged with that rule', (
    tester,
  ) async {
    final calls = _Calls();
    await tester.pumpWidget(cardPage(_section(calls: calls)));

    await tester.tap(find.text('Invited Circle Only'));
    await tester.tap(find.text('Location + Time Restricted'));
    await tester.tap(find.text('Everyone in Room'));

    expect(calls.rules, [
      VotingRule.invitedOnly,
      VotingRule.locationAndTime,
      VotingRule.everyone,
    ]);
  });

  testWidgets('a tap on the bar calls onRadiusChanged', (tester) async {
    final calls = _Calls();
    await tester.pumpWidget(
      cardPage(_section(rule: VotingRule.locationAndTime, calls: calls)),
    );
    final bar = tester.getRect(
      find
          .byWidgetPredicate(
            (widget) =>
                widget is DecoratedBox &&
                widget.decoration is BoxDecoration &&
                (widget.decoration as BoxDecoration).borderRadius ==
                    BorderRadius.circular(999) &&
                (widget.decoration as BoxDecoration).color != null &&
                tester.getSize(find.byWidget(widget)).height == 8,
          )
          .first,
    );

    await tester.tapAt(bar.centerLeft + const Offset(1, 0));

    expect(calls.radii, [10]);
  });

  testWidgets('a tap on the box does not choose the rule again', (
    tester,
  ) async {
    final calls = _Calls();
    await tester.pumpWidget(
      cardPage(_section(rule: VotingRule.locationAndTime, calls: calls)),
    );

    await tester.tap(find.text('Active Window'));

    expect(calls.rules, isEmpty);
  });
}
