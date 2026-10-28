import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/shared/widgets/reconnecting_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The pill *Reconnecting…* of the live room (mini phase 4.16). The numbers come from the
// Figma frame "Music Room — Reconnecting pill" (`17:53682`): 166 x 36, fully round, the
// warning tint on the page color, 14 on the sides, a loader of 16, 8, then the words in
// Inter Medium 12, all in the middle.

Widget _pill({bool disableAnimations = false, double textScale = 1}) {
  return MediaQuery(
    data: MediaQueryData(
      disableAnimations: disableAnimations,
      textScaler: TextScaler.linear(textScale),
    ),
    child: const Align(alignment: Alignment.topLeft, child: ReconnectingPill()),
  );
}

double _turns(WidgetTester tester) {
  final loader = find.descendant(
    of: find.byType(ReconnectingPill),
    matching: find.byType(RotationTransition),
  );
  return tester.widget<RotationTransition>(loader).turns.value;
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('the pill is 166 x 36', (tester) async {
    await tester.pumpWidget(cardPage(_pill()));

    expectSize(tester, find.byType(ReconnectingPill), 166, 36);
  });

  testWidgets(
    'it is fully round: the tint is on the color of the page, so it can be '
    'drawn over the room',
    (tester) async {
      await tester.pumpWidget(cardPage(_pill()));

      final boxes = tester
          .widgetList<DecoratedBox>(
            find.descendant(
              of: find.byType(ReconnectingPill),
              matching: find.byType(DecoratedBox),
            ),
          )
          .map((box) => box.decoration as BoxDecoration)
          .toList();
      expect(boxes, hasLength(2));
      expect(boxes[0].color, AppColors.backgroundPage);
      expect(boxes[1].color, AppColors.surfaceWarningTint);
      expect(boxes[0].borderRadius, BorderRadius.circular(999));
      expect(boxes[1].borderRadius, BorderRadius.circular(999));
    },
  );

  testWidgets('the loader is 16 x 16 in the warning color', (tester) async {
    await tester.pumpWidget(cardPage(_pill()));

    final icon = iconNamed('loader_circle_16.svg');
    expectSize(tester, icon, 16, 16);
    expect(
      iconColor(tester, 'loader_circle_16.svg'),
      const ColorFilter.mode(AppColors.textWarning, BlendMode.srcIn),
    );
  });

  testWidgets(
    'the words are Inter Medium 12 in the warning color, 8 after the loader',
    (tester) async {
      await tester.pumpWidget(cardPage(_pill()));

      final style = styleOf(tester, 'Reconnecting…');
      expect(style.fontSize, 12);
      expect(style.fontWeight, FontWeight.w500);
      expect(style.color, AppColors.textWarning);
      expect(style.fontFamily, AppText.body12Medium.fontFamily);
      final icon = tester.getRect(iconNamed('loader_circle_16.svg'));
      final words = tester.getRect(find.text('Reconnecting…'));
      expect(words.left - icon.right, 8);
    },
  );

  testWidgets('the loader and the words are in the middle of the pill', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(_pill()));

    final pill = tester.getRect(find.byType(ReconnectingPill));
    final icon = tester.getRect(iconNamed('loader_circle_16.svg'));
    final words = tester.getRect(find.text('Reconnecting…'));
    expect(icon.left - pill.left, closeTo(pill.right - words.right, 0.01));
    expect(icon.center.dy, closeTo(pill.center.dy, 0.01));
    expect(words.center.dy, closeTo(pill.center.dy, 0.01));
  });

  testWidgets('the loader turns once a second', (tester) async {
    await tester.pumpWidget(cardPage(_pill()));
    expect(_turns(tester), 0);

    await tester.pump(const Duration(milliseconds: 250));
    expect(_turns(tester), closeTo(0.25, 0.001));
    await tester.pump(const Duration(milliseconds: 250));
    expect(_turns(tester), closeTo(0.5, 0.001));
    // A second after the start it begins again.
    await tester.pump(const Duration(milliseconds: 750));
    expect(_turns(tester), closeTo(0.25, 0.001));
  });

  testWidgets('a phone that asks for no animation gets a loader that stays', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(_pill(disableAnimations: true)));

    await tester.pump(const Duration(milliseconds: 500));

    expect(_turns(tester), 0);
  });

  testWidgets('the loader starts and stops when the setting changes', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(_pill(disableAnimations: true)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(_turns(tester), 0);

    await tester.pumpWidget(cardPage(_pill()));
    await tester.pump(const Duration(milliseconds: 300));
    expect(_turns(tester), closeTo(0.3, 0.001));

    await tester.pumpWidget(cardPage(_pill(disableAnimations: true)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(_turns(tester), closeTo(0.3, 0.001));
  });

  testWidgets('a screen reader reads Reconnecting… and it is a live region', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(cardPage(_pill()));

    final node = tester.getSemantics(find.bySemanticsLabel('Reconnecting…'));
    expect(node.label, 'Reconnecting…');
    expect(node.flagsCollection.isLiveRegion, isTrue);
    handle.dispose();
  });

  testWidgets('under a parent with words it stays a node of its own', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      cardPage(Semantics(label: 'The page', child: _pill())),
    );

    expect(find.bySemanticsLabel('Reconnecting…'), findsOneWidget);
    expect(find.bySemanticsLabel('The page'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('a big text size does not break it: the words stay on one line, 14 from the '
      'edge, and are cut with ...', (tester) async {
    await tester.pumpWidget(cardPage(_pill(textScale: 3)));

    expect(tester.takeException(), isNull);
    expectSize(tester, find.byType(ReconnectingPill), 166, 36);
    final pill = tester.getRect(find.byType(ReconnectingPill));
    final words = tester.getRect(find.text('Reconnecting…'));
    expect(pill.right - words.right, 14);
    expect(
      pill.left + 14,
      tester.getRect(iconNamed('loader_circle_16.svg')).left,
    );
    expectSize(tester, iconNamed('loader_circle_16.svg'), 16, 16);
    final text = tester.widget<Text>(find.text('Reconnecting…'));
    expect(text.maxLines, 1);
    expect(text.overflow, TextOverflow.ellipsis);
  });
}
