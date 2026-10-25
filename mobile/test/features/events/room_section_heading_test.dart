import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/features/events/room_section_heading.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The heading of a block of the Create Room form (mini phase 4.7): Figma `1:1113` and
// `1:1185`.

Widget _heading({String title = 'Room Identity'}) {
  return RoomSectionHeading(
    iconAsset: 'assets/icons/waveform_17.svg',
    iconSize: const Size(15, 16.6667),
    title: title,
  );
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('is 350 x 24', (tester) async {
    await tester.pumpWidget(cardPage(_heading()));

    expect(
      tester.getRect(find.byType(RoomSectionHeading)),
      const Rect.fromLTWH(0, 0, 350, 24),
    );
  });

  testWidgets('the icon has the size that it is given, is cyan and is in the '
      'middle of the 24', (tester) async {
    await tester.pumpWidget(cardPage(_heading()));

    final icon = iconNamed('waveform_17.svg');
    expectSize(tester, icon, 15, 16.6667);
    expect(tester.getRect(icon).left, 0);
    expect(tester.getCenter(icon).dy, 12);
    expect(
      iconColor(tester, 'waveform_17.svg'),
      const ColorFilter.mode(AppColors.actionPrimary, BlendMode.srcIn),
    );
  });

  testWidgets('the title is 8 after the icon: Plus Jakarta SemiBold 18, a line '
      'of 24, tracking -0.45', (tester) async {
    await tester.pumpWidget(cardPage(_heading()));

    final rect = tester.getRect(find.text('Room Identity'));
    expect(rect.left, closeTo(23, 0.001));
    expect(rect.height, 24);
    final style = tester.widget<Text>(find.text('Room Identity')).style!;
    expect(style.fontFamily, AppText.titleFont);
    expect(style.fontWeight, FontWeight.w600);
    expect(style.fontSize, 18);
    expect(style.height, closeTo(24 / 18, 0.001));
    expect(style.letterSpacing, -0.45);
  });

  testWidgets('a long title stays on one line, with three dots', (
    tester,
  ) async {
    await tester.pumpWidget(
      cardPage(_heading(title: 'A very long title ' * 10)),
    );

    final text = tester.widget<Text>(find.textContaining('A very long title'));
    expect(text.maxLines, 1);
    expect(text.overflow, TextOverflow.ellipsis);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'a word on the right: cyan, Inter Medium 12 with a line of 16, on '
    'the right edge, in the middle of the 24',
    (tester) async {
      await tester.pumpWidget(
        cardPage(
          const RoomSectionHeading(
            iconAsset: 'assets/icons/ballot_16.svg',
            iconSize: Size(15, 16.23),
            title: 'Democratic Voting Rules',
            trailing: 'Core Architecture',
          ),
        ),
      );

      final word = tester.getRect(find.text('Core Architecture'));
      expect(word.right, 350);
      expect(word.height, 16);
      expect(word.center.dy, 12);
      final style = tester.widget<Text>(find.text('Core Architecture')).style!;
      expect(style.fontWeight, FontWeight.w500);
      expect(style.fontSize, 12);
      expect(style.height, closeTo(16 / 12, 0.001));
      expect(style.letterSpacing, 0.24);
      expect(style.color, AppColors.actionPrimary);
      // The title stays on the left, as wide as its text.
      final title = tester.getRect(find.text('Democratic Voting Rules'));
      expect(title.left, closeTo(23, 0.001));
      expect(title.right, lessThan(word.left));
    },
  );

  testWidgets('with no word on the right the title is not pushed', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(_heading()));

    expect(find.text('Core Architecture'), findsNothing);
    final title = tester.getRect(find.text('Room Identity'));
    expect(title.left, closeTo(23, 0.001));
    // As wide as its own text, not as wide as the line.
    expect(title.width, lessThan(200));
  });

  testWidgets('a long title leaves room for the word and stays on one line', (
    tester,
  ) async {
    await tester.pumpWidget(
      cardPage(
        RoomSectionHeading(
          iconAsset: 'assets/icons/ballot_16.svg',
          iconSize: const Size(15, 16.23),
          title: 'A very long title ' * 10,
          trailing: 'Core Architecture',
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(tester.getRect(find.text('Core Architecture')).right, 350);
    final title = tester.getRect(find.textContaining('A very long title'));
    expect(
      tester.getRect(find.text('Core Architecture')).left - title.right,
      12,
    );
  });
}
