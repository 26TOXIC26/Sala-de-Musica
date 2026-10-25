import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/features/events/live_room_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The top of the live room page (mini phase 4.13). The numbers come from the Figma frame
// `1:1355`, block `1:1366`: 350 wide, 107 high.

Widget _header({
  String chip = 'LIVE ROOM',
  String title = 'Sunday Rooftop Session',
  String host = 'Maya Lin',
  bool isPublic = true,
  String? voting = 'Voting active',
}) {
  return LiveRoomHeader(
    chipLabel: chip,
    title: title,
    hostName: host,
    isPublic: isPublic,
    votingLabel: voting,
  );
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets(
    'is 350 wide and about 107 high (24, 4, 37, 4, then the two meta lines)',
    (tester) async {
      await tester.pumpWidget(cardPage(_header()));

      final size = tester.getSize(find.byType(LiveRoomHeader));
      expect(size.width, 350);
      // Figma: 107; the two meta lines are 18 + 3.75 + 16.
      expect(size.height, closeTo(106.75, 0.01));
    },
  );

  testWidgets(
    'the chip is 24 high at the top left: the card color, a cyan dot of 8, '
    '10 and 4 inside',
    (tester) async {
      await tester.pumpWidget(cardPage(_header()));

      final text = tester.getRect(find.text('LIVE ROOM'));
      expect(text.left, 10 + 8 + 4);
      expect(text.top, 4);
      expect(text.height, 16);
      final chip = tester.getRect(
        find
            .ancestor(
              of: find.text('LIVE ROOM'),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect(chip, Rect.fromLTWH(0, 0, 10 + 8 + 4 + text.width + 10, 24));
      final decoration = decorationAround(tester, find.text('LIVE ROOM'));
      expect(decoration.color, AppColors.surfaceCard);
      expect(decoration.borderRadius, BorderRadius.circular(999));
    },
  );

  testWidgets(
    'the chip words are Inter SemiBold 12, a line of 16, tracking 0.3, '
    'cyan, in capital letters',
    (tester) async {
      await tester.pumpWidget(cardPage(_header(chip: 'live room')));

      final style = styleOf(tester, 'LIVE ROOM');
      expect(style.fontWeight, FontWeight.w600);
      expect(style.fontSize, 12);
      expect(style.height, closeTo(16 / 12, 0.001));
      expect(style.letterSpacing, 0.3);
      expect(style.color, AppColors.actionPrimary);
    },
  );

  testWidgets('the dot of the chip is cyan and 8 wide', (tester) async {
    await tester.pumpWidget(cardPage(_header()));

    final dot = find.byWidgetPredicate(
      (widget) =>
          widget is DecoratedBox &&
          widget.decoration is BoxDecoration &&
          (widget.decoration as BoxDecoration).shape == BoxShape.circle,
    );
    expect(tester.getRect(dot), const Rect.fromLTWH(10, 8, 8, 8));
    expect(
      (tester.widget<DecoratedBox>(dot).decoration as BoxDecoration).color,
      AppColors.actionPrimary,
    );
  });

  testWidgets(
    'the title is 4 under the chip, with 2 above: Plus Jakarta Bold 28, a '
    'line of 35, tracking -0.7',
    (tester) async {
      await tester.pumpWidget(cardPage(_header()));

      final rect = tester.getRect(find.text('Sunday Rooftop Session'));
      expect(rect.left, 0);
      expect(rect.top, 24 + 4 + 2);
      expect(rect.height, 35);
      final style = styleOf(tester, 'Sunday Rooftop Session');
      expect(style.fontFamily, AppText.titleFont);
      expect(style.fontWeight, FontWeight.w700);
      expect(style.fontSize, 28);
      expect(style.height, closeTo(35 / 28, 0.001));
      expect(style.letterSpacing, -0.7);
      expect(style.color, AppColors.textPrimary);
    },
  );

  testWidgets('a long title takes more lines and pushes the meta lines down', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(_header(title: 'A very long name ' * 6)));

    final title = tester.getRect(find.textContaining('A very long name'));
    expect(title.height, greaterThan(70));
    expect(tester.getRect(find.text('Hosted by')).top, title.bottom + 4);
  });

  testWidgets(
    'Hosted by is 4 under the title: Inter Regular 12, a line of 18, soft; '
    'the name is 4 after it: Inter Medium 12, a line of 16',
    (tester) async {
      await tester.pumpWidget(cardPage(_header()));

      final hosted = tester.getRect(find.text('Hosted by'));
      expect(hosted.left, 0);
      expect(hosted.top, 24 + 4 + 37 + 4);
      expect(hosted.height, 18);
      final hostedStyle = styleOf(tester, 'Hosted by');
      expect(hostedStyle.fontWeight, FontWeight.w400);
      expect(hostedStyle.color, AppColors.textSoft);
      expect(hostedStyle.letterSpacing, 0.12);
      final name = tester.getRect(find.text('Maya Lin'));
      expect(name.left, hosted.right + 4);
      expect(name.height, 16);
      final nameStyle = styleOf(tester, 'Maya Lin');
      expect(nameStyle.fontWeight, FontWeight.w500);
      expect(nameStyle.letterSpacing, 0.24);
      expect(nameStyle.color, AppColors.textPrimary);
    },
  );

  testWidgets(
    'a dot in the muted color, 8 on each side, and then Public Room',
    (tester) async {
      await tester.pumpWidget(cardPage(_header()));

      final name = tester.getRect(find.text('Maya Lin'));
      final dot = tester.getRect(find.text('•'));
      final room = tester.getRect(find.text('Public Room'));
      expect(dot.left, name.right + 8);
      expect(room.left, dot.right + 8);
      expect(styleOf(tester, '•').color, AppColors.textMuted);
      expect(styleOf(tester, 'Public Room').color, AppColors.textSoft);
      expect(room.height, 18);
    },
  );

  testWidgets('a private room says Private Room', (tester) async {
    await tester.pumpWidget(cardPage(_header(isPublic: false)));

    expect(find.text('Private Room'), findsOneWidget);
    expect(find.text('Public Room'), findsNothing);
  });

  testWidgets('a long name of the host stays on one line', (tester) async {
    await tester.pumpWidget(cardPage(_header(host: 'Maya Lin ' * 20)));

    final text = tester.widget<Text>(find.textContaining('Maya Lin'));
    expect(text.maxLines, 1);
    expect(text.overflow, TextOverflow.ellipsis);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'the line Voting active is under the meta line with 3.75 between: an '
    'icon of 9 x 9.7 and the words in the warning color',
    (tester) async {
      await tester.pumpWidget(cardPage(_header()));

      final hosted = tester.getRect(find.text('Hosted by'));
      final words = tester.getRect(find.text('Voting active'));
      expect(words.top, hosted.bottom + 3.75);
      expect(words.height, 16);
      expect(words.left, closeTo(9 + 4, 0.001));
      expectSize(tester, iconNamed('vote_9.svg'), 9, 9.738);
      expect(
        iconColor(tester, 'vote_9.svg'),
        const ColorFilter.mode(AppColors.textWarning, BlendMode.srcIn),
      );
      final style = styleOf(tester, 'Voting active');
      expect(style.fontWeight, FontWeight.w500);
      expect(style.height, closeTo(16 / 12, 0.001));
      expect(style.letterSpacing, 0.24);
      expect(style.color, AppColors.textWarning);
    },
  );

  testWidgets('with no voting line there is nothing under the meta line', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(_header(voting: null)));

    expect(find.text('Voting active'), findsNothing);
    expect(iconNamed('vote_9.svg'), findsNothing);
    expect(
      tester.getSize(find.byType(LiveRoomHeader)).height,
      24 + 4 + 37 + 4 + 18,
    );
  });

  testWidgets('nothing is drawn for the listeners', (tester) async {
    await tester.pumpWidget(cardPage(_header()));

    expect(find.textContaining('listening'), findsNothing);
    expect(find.textContaining('Marcus'), findsNothing);
  });

  testWidgets('with no chip words it says LIVE ROOM', (tester) async {
    await tester.pumpWidget(
      cardPage(const LiveRoomHeader(title: 'x', hostName: 'y', isPublic: true)),
    );

    expect(find.text('LIVE ROOM'), findsOneWidget);
    expect(find.text('Voting active'), findsNothing);
  });

  testWidgets('the dot has a line of 16', (tester) async {
    await tester.pumpWidget(cardPage(_header()));

    expect(tester.getRect(find.text('•')).height, 16);
  });
}
