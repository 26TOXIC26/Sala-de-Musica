import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/features/events/review_governance_card.dart';
import 'package:app/features/events/voting_rule.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The card *Voting & Democratic Governance* of the review page (mini phase 4.11). The
// numbers come from the Figma frame "Music Room — Create Room Review" (`1:286`), card
// `1:345`, 350 wide, 16 around the content and 16 between its blocks.

Widget _card({
  VotingRule rule = VotingRule.everyone,
  bool isPublic = true,
  double radius = 50,
}) {
  return ReviewGovernanceCard(
    rule: rule,
    isPublic: isPublic,
    radiusMeters: radius,
  );
}

/// The nearest box with a color around [of].
Rect _boxAround(WidgetTester tester, Finder of) {
  return tester.getRect(
    find.ancestor(of: of, matching: find.byType(DecoratedBox)).first,
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('the title line', () {
    testWidgets(
      'the tile is 27.5 x 32 at (16, 16): the chip color, corners of 8, '
      'with the ballot box of 13.5 x 14.6 in cyan',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        final icon = iconNamed('ballot_16.svg');
        expectSize(tester, icon, 13.5, 14.607);
        final tile = _boxAround(tester, icon);
        expect(tile.left, 16);
        expect(tile.size, const Size(27.5, 32));
        expect(tester.getCenter(icon).dx, closeTo(tile.center.dx, 0.01));
        expect(
          iconColor(tester, 'ballot_16.svg'),
          const ColorFilter.mode(AppColors.actionPrimary, BlendMode.srcIn),
        );
        final decoration = decorationAround(tester, icon);
        expect(decoration.color, AppColors.surfaceChip);
        expect(decoration.borderRadius, BorderRadius.circular(8));
      },
    );

    testWidgets(
      'the title starts 8 after the tile: Inter SemiBold 14, a line of 20, '
      'tracking 0.14',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        final title = tester.getRect(
          find.text('Voting & Democratic Governance'),
        );
        expect(title.left, 16 + 27.5 + 8);
        expect(title.top, 16);
        final style = styleOf(tester, 'Voting & Democratic Governance');
        expect(style.fontWeight, FontWeight.w600);
        expect(style.fontSize, 14);
        expect(style.height, closeTo(20 / 14, 0.001));
        expect(style.letterSpacing, 0.14);
      },
    );

    testWidgets('the line under it is Inter Regular 12, a line of 18, soft', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_card()));

      final title = tester.getRect(find.text('Voting & Democratic Governance'));
      final line = tester.getRect(find.text('Queue curation protocol'));
      expect(line.top, title.bottom);
      expect(line.height, 18);
      final style = styleOf(tester, 'Queue curation protocol');
      expect(style.fontWeight, FontWeight.w400);
      expect(style.color, AppColors.textSoft);
      expect(style.letterSpacing, 0.12);
    });

    testWidgets(
      'the pill is on the right, 16 from the edge: deep green with soft '
      'green words, Inter Medium 12, 8 and 2 inside',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        final pill = _boxAround(tester, find.text('Open'));
        expect(pill.right, 350 - 16);
        expect(pill.height, 20);
        final text = tester.getRect(find.text('Open'));
        expect(text.left - pill.left, 8);
        expect(pill.right - text.right, 8);
        final decoration = decorationAround(tester, find.text('Open'));
        expect(decoration.color, AppColors.surfaceSuccessDeep);
        expect(decoration.borderRadius, BorderRadius.circular(999));
        final style = styleOf(tester, 'Open');
        expect(style.fontWeight, FontWeight.w500);
        expect(style.height, closeTo(16 / 12, 0.001));
        expect(style.letterSpacing, 0.24);
        expect(style.color, AppColors.textSuccessSoft);
      },
    );

    testWidgets('the pill says what the rule is: Open, Curated, Geofence', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_card()));
      expect(find.text('Open'), findsOneWidget);

      await tester.pumpWidget(cardPage(_card(rule: VotingRule.invitedOnly)));
      expect(find.text('Curated'), findsOneWidget);

      await tester.pumpWidget(
        cardPage(_card(rule: VotingRule.locationAndTime)),
      );
      expect(find.text('Geofence'), findsOneWidget);
      expect(find.text('IoT Geofence'), findsNothing);
    });
  });

  group('the two boxes', () {
    testWidgets(
      'are 155 wide, 8 apart, with 8 inside, the chip color and corners of '
      '8',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        final first = _boxAround(tester, find.text('Voting Rule'));
        final second = _boxAround(tester, find.text('Visibility'));
        expect(first.left, 16);
        expect(first.width, 155);
        expect(second.left, 16 + 155 + 8);
        expect(second.width, 155);
        expect(second.right, 350 - 16);
        expect(first.height, second.height);
        expect(tester.getRect(find.text('Voting Rule')).left, 16 + 8);
        expect(tester.getRect(find.text('Voting Rule')).top, first.top + 8);
        final decoration = decorationAround(tester, find.text('Voting Rule'));
        expect(decoration.color, AppColors.surfaceChip);
        expect(decoration.borderRadius, BorderRadius.circular(8));
      },
    );

    testWidgets(
      'are 16 under the title line, and each has a label, a value with an '
      'icon, and a note',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        final title = tester.getRect(find.text('Queue curation protocol'));
        final box = _boxAround(tester, find.text('Voting Rule'));
        // The title line is as high as its two texts (20 + 18), more than the tile.
        expect(box.top, title.bottom + 16);
        final label = tester.getRect(find.text('Voting Rule'));
        final value = tester.getRect(find.text('Everyone'));
        final note = tester.getRect(find.text('Open to all guests'));
        expect(value.top - label.bottom, 3.5);
        expect(value.height, 20);
        expect(note.top - value.bottom, 3.5);
        expect(note.height, 15);
        expect(box.bottom - note.bottom, 8);
      },
    );

    testWidgets(
      'the label is Inter Medium 12 in soft, the value Inter SemiBold 14, the '
      'note Inter Regular 12 with a line of 15',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        final label = styleOf(tester, 'Voting Rule');
        expect(label.fontWeight, FontWeight.w500);
        expect(label.color, AppColors.textSoft);
        expect(label.letterSpacing, 0.24);
        final value = styleOf(tester, 'Everyone');
        expect(value.fontWeight, FontWeight.w600);
        expect(value.fontSize, 14);
        expect(value.height, closeTo(20 / 14, 0.001));
        expect(value.letterSpacing, 0.14);
        final note = styleOf(tester, 'Open to all guests');
        expect(note.fontWeight, FontWeight.w400);
        expect(note.height, closeTo(15 / 12, 0.001));
        expect(note.color, AppColors.textSoft);
      },
    );

    testWidgets('the icon is cyan and 4 before the value', (tester) async {
      await tester.pumpWidget(cardPage(_card()));

      expect(
        iconColor(tester, 'users_12.svg'),
        const ColorFilter.mode(AppColors.actionPrimary, BlendMode.srcIn),
      );
      final value = tester.getRect(find.text('Everyone'));
      // The icon has a place of 13.33 wide, then 4.
      expect(value.left, 16 + 8 + 13.3333 + 4);
    });

    testWidgets(
      'the rule Everyone: Everyone, Open to all guests, a public room',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        expect(find.text('Everyone'), findsOneWidget);
        expect(find.text('Open to all guests'), findsOneWidget);
        expect(find.text('Public'), findsOneWidget);
        expect(find.text('Anyone can find it'), findsOneWidget);
        expect(iconNamed('globe_13.svg'), findsOneWidget);
      },
    );

    testWidgets('the rule Invited only: Invited only, Only people you invite', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_card(rule: VotingRule.invitedOnly)));

      expect(find.text('Invited only'), findsOneWidget);
      expect(find.text('Only people you invite'), findsOneWidget);
      expect(iconNamed('users_12.svg'), findsOneWidget);
    });

    testWidgets(
      'the rule Location + Time: the radius with a target, and the check of '
      'presence',
      (tester) async {
        await tester.pumpWidget(
          cardPage(_card(rule: VotingRule.locationAndTime, radius: 80)),
        );

        expect(find.text('80 m Radial'), findsOneWidget);
        expect(find.text('Physical presence check'), findsOneWidget);
        expectSize(tester, iconNamed('target_13.svg'), 13.3333, 13.3333);
        expect(iconNamed('users_12.svg'), findsNothing);
      },
    );

    testWidgets('a radius that is not whole is rounded: 49.6 is 50 m', (
      tester,
    ) async {
      await tester.pumpWidget(
        cardPage(_card(rule: VotingRule.locationAndTime, radius: 49.6)),
      );

      expect(find.text('50 m Radial'), findsOneWidget);
    });

    testWidgets(
      'a private room says Private, with a lock, and who can find it',
      (tester) async {
        await tester.pumpWidget(cardPage(_card(isPublic: false)));

        expect(find.text('Private'), findsOneWidget);
        expect(find.text('Only invited people can find it'), findsOneWidget);
        expect(iconNamed('lock_14.svg'), findsOneWidget);
        expect(iconNamed('globe_13.svg'), findsNothing);
        expect(find.text('Public'), findsNothing);
      },
    );

    testWidgets(
      'a private room says that everyone in the room votes, with no exception',
      (tester) async {
        await tester.pumpWidget(cardPage(_card(isPublic: false)));

        expect(find.text('Everyone'), findsOneWidget);
        expect(find.text('Everyone in the room'), findsOneWidget);
        expect(find.text('Open to all guests'), findsNothing);
        expect(find.text(privateRoomVotingText), findsOneWidget);
        expect(find.textContaining('Unrestricted'), findsNothing);
      },
    );

    testWidgets('a public room keeps its own words for the rule Everyone', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_card()));

      expect(find.text('Open to all guests'), findsOneWidget);
      expect(find.text(VotingRule.everyone.description), findsOneWidget);
      expect(find.text(privateRoomVotingText), findsNothing);
    });
  });

  group('the dark box', () {
    testWidgets(
      'is 16 under the two boxes: the page color, corners of 8, 8 inside',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        final boxes = _boxAround(tester, find.text('Voting Rule'));
        final dark = _boxAround(tester, find.text('Open Voting'));
        expect(dark.top, boxes.bottom + 16);
        expect(dark.left, 16);
        expect(dark.width, 318);
        expect(tester.getRect(find.text('Open Voting')).top, dark.top + 8);
        final decoration = decorationAround(tester, find.text('Open Voting'));
        expect(decoration.color, AppColors.backgroundPage);
        expect(decoration.borderRadius, BorderRadius.circular(8));
      },
    );

    testWidgets('the green shield is 10.7 x 13.3, 6 before the title', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_card()));

      final shield = iconNamed('shield_check_13.svg');
      expectSize(tester, shield, 10.6667, 13.3333);
      expect(
        iconColor(tester, 'shield_check_13.svg'),
        const ColorFilter.mode(AppColors.statusSuccess, BlendMode.srcIn),
      );
      final title = tester.getRect(find.text('Open Voting'));
      expect(tester.getRect(shield).left, 16 + 8);
      expect(title.left, closeTo(16 + 8 + 10.6667 + 6, 0.001));
    });

    testWidgets(
      'the title is Inter Medium 12, the text under it is 4 lower: Inter '
      'Regular 12, a line of 19.5, soft',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        final title = tester.getRect(find.text('Open Voting'));
        final text = find.text(VotingRule.everyone.description);
        expect(tester.getRect(text).top, title.bottom + 4);
        final style = styleOf(tester, VotingRule.everyone.description);
        expect(style.fontWeight, FontWeight.w400);
        expect(style.height, closeTo(19.5 / 12, 0.001));
        expect(style.letterSpacing, 0.12);
        expect(style.color, AppColors.textSoft);
        expect(styleOf(tester, 'Open Voting').fontWeight, FontWeight.w500);
      },
    );

    testWidgets('the rule Invited only has its own title and text', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_card(rule: VotingRule.invitedOnly)));

      expect(find.text('Invited Guests Only'), findsOneWidget);
      expect(find.text(VotingRule.invitedOnly.description), findsOneWidget);
    });

    testWidgets(
      'the rule Location + Time says Perimeter Permissions Enforced and uses '
      'the radius',
      (tester) async {
        await tester.pumpWidget(
          cardPage(_card(rule: VotingRule.locationAndTime, radius: 80)),
        );

        expect(find.text('Perimeter Permissions Enforced'), findsOneWidget);
        expect(
          find.textContaining('Only people inside 80 m of your position'),
          findsOneWidget,
        );
        expect(
          find.textContaining('can still tune into the live broadcast'),
          findsOneWidget,
        );
      },
    );

    testWidgets('the card ends 16 under the dark box', (tester) async {
      await tester.pumpWidget(cardPage(_card()));

      final dark = _boxAround(tester, find.text('Open Voting'));
      expect(
        tester.getRect(find.byType(ReviewGovernanceCard)).bottom - dark.bottom,
        16,
      );
    });
  });

  testWidgets('nothing is drawn for the promotion mark or the crossfade', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(_card(rule: VotingRule.locationAndTime)));

    expect(find.textContaining('Promotion'), findsNothing);
    expect(find.textContaining('Upvotes'), findsNothing);
    expect(find.textContaining('crossfade'), findsNothing);
    expect(AppText.bodyFont, isNotEmpty);
  });

  group('more checks from the break run (4.11)', () {
    testWidgets('the card has the shadow of the header of the player', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_card()));

      final decoration = tester
          .widgetList<DecoratedBox>(find.byType(DecoratedBox))
          .map((box) => box.decoration)
          .whereType<BoxDecoration>()
          .firstWhere(
            (d) => d.color == AppColors.surfaceTextField && d.boxShadow != null,
          );
      expect(decoration.boxShadow, AppShadows.playerHeader);
    });

    testWidgets('the rule Location + Time says its whole sentence', (
      tester,
    ) async {
      await tester.pumpWidget(
        cardPage(_card(rule: VotingRule.locationAndTime, radius: 80)),
      );

      expect(
        find.text(
          'Only people inside 80 m of your position, during the time window, '
          'can vote on upcoming tracks. Listeners outside this area can still '
          'tune into the live broadcast.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('the line under the title starts where the title starts', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_card()));

      expect(
        tester.getRect(find.text('Queue curation protocol')).left,
        tester.getRect(find.text('Voting & Democratic Governance')).left,
      );
    });

    testWidgets('the title stops 8 before the pill', (tester) async {
      await tester.pumpWidget(
        cardPage(_card(rule: VotingRule.locationAndTime)),
      );

      final pill = tester.getRect(
        find
            .ancestor(
              of: find.text('Geofence'),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final title = tester.getRect(find.text('Voting & Democratic Governance'));
      // The title takes two lines here, so its box is as wide as the room it has.
      expect(title.height, 40);
      expect(pill.left - title.right, 8);
    });

    testWidgets(
      'the label of a box has a line of 16, the title of the dark box too, '
      'with a tracking of 0.24',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        final label = styleOf(tester, 'Voting Rule');
        expect(label.height, closeTo(16 / 12, 0.001));
        final title = styleOf(tester, 'Open Voting');
        expect(title.height, closeTo(16 / 12, 0.001));
        expect(title.letterSpacing, 0.24);
      },
    );

    testWidgets('the text of the dark box starts at its left side', (
      tester,
    ) async {
      // A text of one line, so that its place does not depend on its width.
      await tester.pumpWidget(cardPage(_card(rule: VotingRule.invitedOnly)));

      final text = tester.getRect(
        find.text(VotingRule.invitedOnly.description),
      );
      expect(text.left, 16 + 8);
    });
  });
}
