import 'package:app/app/theme/app_colors.dart';
import 'package:app/features/home/home_empty_card.dart';
import 'package:app/shared/widgets/small_pill_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// What a part of Home shows when it has nothing: an icon in a rounded square, the sentence, a
// short line that says what to do, and a small button that does it.

Widget _card({VoidCallback? onAction}) => HomeEmptyCard(
  iconAsset: 'assets/icons/broadcast_15.svg',
  message: 'No live rooms right now.',
  hint: 'Start one and let your friends vote.',
  actionLabel: 'Create a room',
  onAction: onAction ?? () {},
);

/// The card in a column of [width], on a window that is wide enough.
Widget _inColumn(double width, {VoidCallback? onAction}) => MaterialApp(
  home: Scaffold(
    body: Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: width,
        child: _card(onAction: onAction),
      ),
    ),
  ),
);

Rect _rect(WidgetTester tester, Finder finder) => tester.getRect(finder);

void main() {
  setUpAll(loadAppFonts);

  group('a phone (350 wide)', () {
    testWidgets('the icon (44) and the words side by side, the button under '
        'the words: 116 high', (tester) async {
      await tester.pumpWidget(
        cardPage(Align(alignment: Alignment.topLeft, child: _card())),
      );

      final card = _rect(tester, find.byType(HomeEmptyCard));
      expect(card.size, const Size(350, 116));
      final square = _rect(
        tester,
        find
            .ancestor(
              of: iconNamed('broadcast_15.svg'),
              matching: find.byType(SizedBox),
            )
            .first,
      );
      expect(square.size, const Size(44, 44));
      expect(square.left, 16);
      expect(square.top, 16);
      final message = _rect(tester, find.text('No live rooms right now.'));
      final hint = _rect(
        tester,
        find.text('Start one and let your friends vote.'),
      );
      final button = _rect(tester, find.byType(SmallPillButton));
      expect(message.left, 16 + 44 + 14);
      expect(message.top, 16);
      expect(message.height, 20);
      expect(hint.top, message.bottom + 2);
      expect(hint.height, 18);
      expect(button.left, message.left);
      expect(button.top, hint.bottom + 12);
      expect(button.height, 32);
      expect(button.bottom, 116 - 16);
    });

    testWidgets('the card: the chip color, a thin line, corners of 16', (
      tester,
    ) async {
      await tester.pumpWidget(
        cardPage(Align(alignment: Alignment.topLeft, child: _card())),
      );

      final box = decorationAround(
        tester,
        find.text('No live rooms right now.'),
      );
      expect(box.color, AppColors.surfaceChip);
      expect(box.border, Border.all(color: AppColors.borderSubtle));
      expect(box.borderRadius, BorderRadius.circular(16));
    });

    testWidgets('the icon is teal on a teal tint with a thin teal line', (
      tester,
    ) async {
      await tester.pumpWidget(
        cardPage(Align(alignment: Alignment.topLeft, child: _card())),
      );

      final square = decorationAround(tester, iconNamed('broadcast_15.svg'));
      expect(square.color, AppColors.surfaceTealTint);
      expect(square.borderRadius, BorderRadius.circular(14));
      expect(
        square.border,
        Border.all(color: AppColors.actionPrimary.withValues(alpha: 0.25)),
      );
      expect(
        iconColor(tester, 'broadcast_15.svg'),
        const ColorFilter.mode(AppColors.accentCyan, BlendMode.srcIn),
      );
    });

    testWidgets(
      'the sentence is bright, the line soft, the button an outline',
      (tester) async {
        await tester.pumpWidget(
          cardPage(Align(alignment: Alignment.topLeft, child: _card())),
        );

        expect(
          styleOf(tester, 'No live rooms right now.').color,
          AppColors.textPrimary,
        );
        expect(
          styleOf(tester, 'Start one and let your friends vote.').color,
          AppColors.textSoft,
        );
        expect(
          tester.widget<SmallPillButton>(find.byType(SmallPillButton)).kind,
          SmallPillKind.outline,
        );
      },
    );
  });

  group('a wide page', () {
    testWidgets('the button is at the right end, in the middle of the height: '
        '76 high', (tester) async {
      tester.view.physicalSize = const Size(1000, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_inColumn(700));

      final card = _rect(tester, find.byType(HomeEmptyCard));
      final button = _rect(tester, find.byType(SmallPillButton));
      expect(card.size, const Size(700, 76));
      expect(button.right, card.right - 16);
      expect(button.center.dy, card.center.dy);
      // The words are beside the icon, in the middle of its 44.
      final message = _rect(tester, find.text('No live rooms right now.'));
      expect(message.left, 16 + 44 + 14);
      expect(message.top, 18);
    });

    testWidgets('560 is where the button leaves the words', (tester) async {
      tester.view.physicalSize = const Size(1000, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_inColumn(HomeEmptyCard.wideMinWidth - 1));
      final under = _rect(tester, find.byType(SmallPillButton));
      expect(
        under.top,
        greaterThan(
          _rect(
            tester,
            find.text('Start one and let your friends vote.'),
          ).bottom,
        ),
      );

      await tester.pumpWidget(_inColumn(HomeEmptyCard.wideMinWidth));
      final right = _rect(tester, find.byType(SmallPillButton));
      expect(
        right.left,
        greaterThan(
          _rect(
            tester,
            find.text('Start one and let your friends vote.'),
          ).right,
        ),
      );
    });
  });

  testWidgets('a tap on the button calls onAction, and the screen reader hears '
      'a button', (tester) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(cardPage(_card(onAction: () => taps++)));

    await tester.tap(find.text('Create a room'));

    expect(taps, 1);
    expect(find.bySemanticsLabel('Create a room'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('long words are cut by the width, nothing breaks on 320', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_inColumn(280));

    expect(tester.takeException(), isNull);
  });
}
