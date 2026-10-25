import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/features/events/events_section_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The line above each section of the Events tab (mini phase 4.5). The numbers come
// from the Figma frame "Music Room — Events Discovery" (`1:502`): 350 wide, 24 high,
// the title on the left (Plus Jakarta SemiBold 18) and a small word on the right.

Widget _header({
  String title = 'Your Invitations',
  String label = '1 pending',
  Color labelColor = AppColors.textSoft,
  String? leading,
  bool chevron = false,
  VoidCallback? onTap,
}) {
  return EventsSectionHeader(
    title: title,
    label: label,
    labelColor: labelColor,
    leadingIconAsset: leading,
    showChevron: chevron,
    onLabelTap: onTap,
  );
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('is 350 x 24', (tester) async {
    await tester.pumpWidget(cardPage(_header()));

    expect(
      tester.getRect(find.byType(EventsSectionHeader)),
      const Rect.fromLTWH(0, 0, 350, 24),
    );
  });

  testWidgets('the title is Plus Jakarta SemiBold 18 — 24, tracking -0.09, at '
      'the left', (tester) async {
    await tester.pumpWidget(cardPage(_header()));

    final rect = tester.getRect(find.text('Your Invitations'));
    expect(rect.left, 0);
    expect(rect.top, 0);
    expect(rect.height, 24);
    final style = styleOf(tester, 'Your Invitations');
    expect(style.fontFamily, AppText.titleFont);
    expect(style.fontWeight, FontWeight.w600);
    expect(style.fontSize, 18);
    expect(style.height, closeTo(24 / 18, 0.001));
    expect(style.letterSpacing, -0.09);
    expect(style.color, AppColors.textPrimary);
  });

  testWidgets('the word is at the right edge, in the middle of the 24: Inter '
      'Medium 12 — 16, tracking 0.24', (tester) async {
    await tester.pumpWidget(cardPage(_header()));

    final rect = tester.getRect(find.text('1 pending'));
    expect(rect.right, 350);
    expect(rect.top, 4);
    expect(rect.height, 16);
    final style = styleOf(tester, '1 pending');
    expect(style.fontFamily, AppText.bodyFont);
    expect(style.fontWeight, FontWeight.w500);
    expect(style.fontSize, 12);
    expect(style.height, closeTo(16 / 12, 0.001));
    expect(style.letterSpacing, 0.24);
  });

  testWidgets('the word has the color it is given', (tester) async {
    await tester.pumpWidget(cardPage(_header()));
    expect(styleOf(tester, '1 pending').color, AppColors.textSoft);

    await tester.pumpWidget(
      cardPage(
        _header(label: 'Radar active', labelColor: AppColors.actionPrimary),
      ),
    );
    expect(styleOf(tester, 'Radar active').color, AppColors.actionPrimary);
  });

  testWidgets('a green icon of 13.5 before the title, 6 away, in the middle', (
    tester,
  ) async {
    await tester.pumpWidget(
      cardPage(
        _header(
          title: 'Live Near You',
          label: 'Radar active',
          leading: 'assets/icons/navigation_13.svg',
        ),
      ),
    );

    final icon = iconNamed('navigation_13.svg');
    expect(tester.getRect(icon), const Rect.fromLTWH(0, 5.25, 13.5, 13.5));
    expect(
      iconColor(tester, 'navigation_13.svg'),
      const ColorFilter.mode(AppColors.statusSuccess, BlendMode.srcIn),
    );
    expect(tester.getRect(find.text('Live Near You')).left, 19.5);
  });

  testWidgets('with no icon the title starts at 0', (tester) async {
    await tester.pumpWidget(cardPage(_header()));

    expect(find.byType(EventsSectionHeader), findsOneWidget);
    expect(iconNamed('navigation_13.svg'), findsNothing);
    expect(tester.getRect(find.text('Your Invitations')).left, 0);
  });

  testWidgets('a small arrow of 4.3 x 7 after the word, 2 away, in the color '
      'of the word', (tester) async {
    await tester.pumpWidget(
      cardPage(
        _header(
          title: 'Popular Tonight',
          label: 'See all',
          labelColor: AppColors.actionPrimary,
          chevron: true,
        ),
      ),
    );

    final arrow = iconNamed('chevron_right_7.svg');
    final word = tester.getRect(find.text('See all'));
    final rect = tester.getRect(arrow);
    expect(rect.right, closeTo(350, 0.01));
    expect(rect.left - word.right, closeTo(2, 0.01));
    expectSize(tester, arrow, 4.3167, 7);
    expect(
      iconColor(tester, 'chevron_right_7.svg'),
      const ColorFilter.mode(AppColors.actionPrimary, BlendMode.srcIn),
    );
    // In the middle of the line of 24.
    expect(rect.center.dy, 12);
  });

  testWidgets('no arrow when it is not asked', (tester) async {
    await tester.pumpWidget(cardPage(_header()));

    expect(iconNamed('chevron_right_7.svg'), findsNothing);
  });

  testWidgets('a tap on the word calls onLabelTap; it is a button then', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(
      cardPage(_header(label: 'See all', onTap: () => taps++)),
    );

    await tester.tap(find.text('See all'));
    expect(taps, 1);
    final node = tester.getSemantics(find.bySemanticsLabel('See all'));
    expect(node.flagsCollection.isButton, isTrue);
    handle.dispose();
  });

  testWidgets('with no onLabelTap the word is only a text', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(cardPage(_header(label: '1 pending')));

    final node = tester.getSemantics(find.bySemanticsLabel('1 pending'));
    expect(node.flagsCollection.isButton, isFalse);
    expect(find.byType(GestureDetector), findsNothing);
    handle.dispose();
  });

  testWidgets('a long title is cut with three dots and the word stays', (
    tester,
  ) async {
    await tester.pumpWidget(
      cardPage(
        _header(
          title: 'A very long title of a section that cannot fit in the line',
          label: 'Radar active',
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    final title = tester.widget<Text>(find.textContaining('A very long title'));
    expect(title.maxLines, 1);
    expect(title.overflow, TextOverflow.ellipsis);
    expect(tester.getRect(find.text('Radar active')).right, 350);
  });

  testWidgets('with no options there is no arrow, no icon and no tap', (
    tester,
  ) async {
    await tester.pumpWidget(
      cardPage(const EventsSectionHeader(title: 'Title', label: 'Word')),
    );

    expect(find.byType(SvgPicture), findsNothing);
    expect(find.byType(GestureDetector), findsNothing);
    // The word has the soft color unless it is given another one.
    expect(styleOf(tester, 'Word').color, AppColors.textSoft);
  });

  testWidgets('a tap on the arrow also calls onLabelTap', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      cardPage(
        _header(
          label: 'See all',
          chevron: true,
          labelColor: AppColors.actionPrimary,
          onTap: () => taps++,
        ),
      ),
    );

    await tester.tap(iconNamed('chevron_right_7.svg'));
    expect(taps, 1);
  });

  testWidgets('the word that can be tapped is its own node for a screen reader '
      'with its label only', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      cardPage(
        _header(title: 'Popular Tonight', label: 'See all', onTap: () {}),
      ),
    );

    expect(
      tester.getSemantics(find.bySemanticsLabel('See all')).label,
      'See all',
    );
    handle.dispose();
  });

  testWidgets('with no label there is nothing on the right, and no tap', (
    tester,
  ) async {
    await tester.pumpWidget(
      cardPage(
        EventsSectionHeader(
          title: 'Popular Tonight',
          showChevron: true,
          onLabelTap: () {},
        ),
      ),
    );

    // The arrow and the tap belong to the word: without the word there is none.
    expect(find.byType(SvgPicture), findsNothing);
    expect(find.byType(GestureDetector), findsNothing);
    expect(find.text('Popular Tonight'), findsOneWidget);
    expect(
      tester.getRect(find.byType(EventsSectionHeader)),
      const Rect.fromLTWH(0, 0, 350, 24),
    );
  });
}
