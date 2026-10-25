import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/features/events/room_place_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The card of the place of the event (mini phase 4.7). The numbers come from the Figma
// frame "Music Room — Create Room" (`1:1098`), card `1:1211`: the chip color, corners
// of 12, 14 inside, a tile of 30.86 x 32, 10, then two lines of text.

Widget _card({
  bool hasPlace = true,
  String title = 'My position',
  String subtitle = '48.8966, 2.3184',
}) {
  return RoomPlaceCard(title: title, subtitle: subtitle, hasPlace: hasPlace);
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('is 350 wide: 14 + 38 (title 20 and one line of 18) + 14', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(_card()));

    expect(
      tester.getRect(find.byType(RoomPlaceCard)),
      const Rect.fromLTWH(0, 0, 350, 66),
    );
  });

  testWidgets('has the chip color and corners of 12', (tester) async {
    await tester.pumpWidget(cardPage(_card()));

    final box = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byType(RoomPlaceCard),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    final decoration = box.decoration as BoxDecoration;
    expect(decoration.color, AppColors.surfaceChip);
    expect(decoration.borderRadius, BorderRadius.circular(12));
  });

  testWidgets(
    'the tile is 30.86 x 32 in the middle of the texts with corners of 8, the dark '
    'green at 60 percent, and a green pin of 12 x 15 in the middle',
    (tester) async {
      await tester.pumpWidget(cardPage(_card()));

      final pin = iconNamed('map_pin_15.svg');
      final tile = find
          .ancestor(of: pin, matching: find.byType(DecoratedBox))
          .first;
      final rect = tester.getRect(tile);
      expect(rect.left, 14);
      // In the middle of the two lines of text (38 high): 14 + 3.
      expect(rect.top, 17);
      expect(rect.width, closeTo(30.86, 0.001));
      expect(rect.height, 32);
      final decoration =
          tester.widget<DecoratedBox>(tile).decoration as BoxDecoration;
      expect(
        decoration.color,
        AppColors.surfaceSuccessDeep.withValues(alpha: 0.6),
      );
      expect(decoration.borderRadius, BorderRadius.circular(8));
      expectSize(tester, pin, 12, 15);
      expect(tester.getCenter(pin), tester.getCenter(tile));
      expect(
        iconColor(tester, 'map_pin_15.svg'),
        const ColorFilter.mode(AppColors.statusSuccess, BlendMode.srcIn),
      );
    },
  );

  testWidgets('with no place the tile and the pin are gray', (tester) async {
    await tester.pumpWidget(cardPage(_card(hasPlace: false)));

    final pin = iconNamed('map_pin_15.svg');
    final tile = find
        .ancestor(of: pin, matching: find.byType(DecoratedBox))
        .first;
    final decoration =
        tester.widget<DecoratedBox>(tile).decoration as BoxDecoration;
    expect(decoration.color, AppColors.surfaceCard);
    expect(
      iconColor(tester, 'map_pin_15.svg'),
      const ColorFilter.mode(AppColors.textMuted, BlendMode.srcIn),
    );
  });

  testWidgets('the name is 10 after the tile: Inter SemiBold 14, a line of 20, '
      'tracking 0.14', (tester) async {
    await tester.pumpWidget(cardPage(_card()));

    final rect = tester.getRect(find.text('My position'));
    expect(rect.left, closeTo(14 + 30.86 + 10, 0.001));
    expect(rect.top, 14);
    expect(rect.height, 20);
    final style = tester.widget<Text>(find.text('My position')).style!;
    expect(style.fontWeight, FontWeight.w600);
    expect(style.fontSize, 14);
    expect(style.height, closeTo(20 / 14, 0.001));
    expect(style.letterSpacing, 0.14);
    expect(style.color, AppColors.textPrimary);
  });

  testWidgets('the line under it is Inter Regular 12, a line of 18, tracking '
      '0.12, soft', (tester) async {
    await tester.pumpWidget(cardPage(_card()));

    final rect = tester.getRect(find.text('48.8966, 2.3184'));
    expect(rect.top, 34);
    expect(rect.height, 18);
    final style = tester.widget<Text>(find.text('48.8966, 2.3184')).style!;
    expect(style.fontFamily, AppText.bodyFont);
    expect(style.fontWeight, FontWeight.w400);
    expect(style.fontSize, 12);
    expect(style.height, closeTo(18 / 12, 0.001));
    expect(style.letterSpacing, 0.12);
    expect(style.color, AppColors.textSoft);
  });

  testWidgets('a line that is too long goes to more lines, and no more than '
      'three', (tester) async {
    await tester.pumpWidget(
      cardPage(_card(subtitle: 'A very long line ' * 20)),
    );

    final text = tester.widget<Text>(find.textContaining('A very long line'));
    expect(text.maxLines, 3);
    expect(text.overflow, TextOverflow.ellipsis);
    expect(tester.getSize(find.textContaining('A very long line')).height, 54);
    expect(
      tester.getSize(find.byType(RoomPlaceCard)).height,
      14 + 20 + 54 + 14,
    );
  });

  testWidgets('a long name stays on one line', (tester) async {
    await tester.pumpWidget(cardPage(_card(title: 'A very long name ' * 10)));

    final text = tester.widget<Text>(find.textContaining('A very long name'));
    expect(text.maxLines, 1);
    expect(text.overflow, TextOverflow.ellipsis);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a card is a card with a place unless it is told not to', (
    tester,
  ) async {
    await tester.pumpWidget(
      cardPage(const RoomPlaceCard(title: 'Here', subtitle: '1, 2')),
    );

    expect(
      iconColor(tester, 'map_pin_15.svg'),
      const ColorFilter.mode(AppColors.statusSuccess, BlendMode.srcIn),
    );
  });

  group('the button (4.10)', () {
    Widget withButton({
      VoidCallback? onAction,
      bool busy = false,
      String label = 'Use my position',
    }) {
      return RoomPlaceCard(
        title: 'No place yet',
        subtitle: 'Add your position.',
        actionLabel: label,
        onAction: onAction ?? () {},
        isBusy: busy,
      );
    }

    testWidgets('a pill on the right: 14 from the edge, the card color, 10 on '
        'the sides and 4 above and under', (tester) async {
      await tester.pumpWidget(cardPage(withButton()));

      final pill = find.ancestor(
        of: find.text('Use my position'),
        matching: find.byType(InkWell),
      );
      final rect = tester.getRect(pill);
      expect(rect.right, 350 - 14);
      expect(rect.height, 24);
      final word = tester.getRect(find.text('Use my position'));
      expect(word.left - rect.left, 10);
      expect(rect.right - word.right, 10);
      final material = tester.widget<Material>(
        find.ancestor(of: pill, matching: find.byType(Material)).first,
      );
      expect(material.color, AppColors.surfaceCard);
      expect(material.shape, const StadiumBorder());
    });

    testWidgets('the word is cyan, Inter Medium 12 with a line of 16 and a '
        'tracking of 0.24', (tester) async {
      await tester.pumpWidget(cardPage(withButton()));

      final style = tester.widget<Text>(find.text('Use my position')).style!;
      expect(style.color, AppColors.actionPrimary);
      expect(style.fontWeight, FontWeight.w500);
      expect(style.fontSize, 12);
      expect(style.height, closeTo(16 / 12, 0.001));
      expect(style.letterSpacing, 0.24);
    });

    testWidgets('the button is in the middle of the card, and the texts leave '
        'it 8 pixels', (tester) async {
      await tester.pumpWidget(cardPage(withButton()));

      final pill = tester.getRect(
        find.ancestor(
          of: find.text('Use my position'),
          matching: find.byType(InkWell),
        ),
      );
      final card = tester.getRect(find.byType(RoomPlaceCard));
      expect(pill.center.dy, closeTo(card.center.dy, 0.01));
      expect(
        pill.left - tester.getRect(find.text('No place yet')).right,
        greaterThanOrEqualTo(8),
      );
    });

    testWidgets('a tap calls onAction', (tester) async {
      var taps = 0;
      await tester.pumpWidget(cardPage(withButton(onAction: () => taps++)));

      await tester.tap(find.text('Use my position'));

      expect(taps, 1);
    });

    testWidgets('while it is busy a small cyan spinner of 10 shows, and a tap '
        'does nothing', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        cardPage(withButton(onAction: () => taps++, busy: true)),
      );

      final spinner = find.byType(CircularProgressIndicator);
      expect(spinner, findsOneWidget);
      expect(tester.getSize(spinner), const Size(10, 10));
      final indicator = tester.widget<CircularProgressIndicator>(spinner);
      expect(indicator.color, AppColors.actionPrimary);
      expect(indicator.strokeWidth, 1.5);
      await tester.tap(find.text('Use my position'));
      expect(taps, 0);
    });

    testWidgets('when it is not busy there is no spinner', (tester) async {
      await tester.pumpWidget(cardPage(withButton()));

      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('a screen reader hears a button; a busy one is not enabled', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(cardPage(withButton()));
      var node = tester.getSemantics(find.bySemanticsLabel('Use my position'));
      expect(node.flagsCollection.isButton, isTrue);
      expect(node.flagsCollection.isEnabled.toBoolOrNull(), isTrue);

      await tester.pumpWidget(cardPage(withButton(busy: true)));
      node = tester.getSemantics(find.bySemanticsLabel('Use my position'));
      expect(node.flagsCollection.isEnabled.toBoolOrNull(), isFalse);
      handle.dispose();
    });

    testWidgets('with no label there is no button', (tester) async {
      await tester.pumpWidget(cardPage(_card()));

      expect(find.byType(InkWell), findsNothing);
    });

    testWidgets(
      'with no isBusy the button is not busy: no spinner, a tap works',
      (tester) async {
        var taps = 0;
        await tester.pumpWidget(
          cardPage(
            RoomPlaceCard(
              title: 'No place yet',
              subtitle: 'Add your position.',
              actionLabel: 'Use my position',
              onAction: () => taps++,
            ),
          ),
        );

        expect(find.byType(CircularProgressIndicator), findsNothing);
        await tester.tap(find.text('Use my position'));
        expect(taps, 1);
      },
    );

    testWidgets('a long line of text stops 8 before the button', (
      tester,
    ) async {
      final subtitle = List.filled(12, 'a long sentence').join(' ');
      await tester.pumpWidget(
        cardPage(
          RoomPlaceCard(
            title: 'No place yet',
            subtitle: subtitle,
            actionLabel: 'Use my position',
            onAction: () {},
          ),
        ),
      );

      final pill = tester.getRect(
        find.ancestor(
          of: find.text('Use my position'),
          matching: find.byType(InkWell),
        ),
      );
      expect(pill.left - tester.getRect(find.text(subtitle)).right, 8);
    });

    testWidgets('the spinner is 6 before the word', (tester) async {
      await tester.pumpWidget(cardPage(withButton(busy: true)));

      final spinner = tester.getRect(find.byType(CircularProgressIndicator));
      final word = tester.getRect(find.text('Use my position'));
      expect(word.left - spinner.right, 6);
      expect(spinner.center.dy, closeTo(word.center.dy, 0.01));
    });

    test('a label with no onAction is refused, and the message says why', () {
      expect(
        () => RoomPlaceCard(title: 'a', subtitle: 'b', actionLabel: 'x'),
        throwsA(
          isA<AssertionError>().having(
            (error) => error.message,
            'message',
            'A button needs onAction.',
          ),
        ),
      );
    });
  });

  group('a problem (4.10)', () {
    testWidgets(
      'the sentence takes the place of the line, in the error color',
      (tester) async {
        await tester.pumpWidget(
          cardPage(
            const RoomPlaceCard(
              title: 'No place yet',
              subtitle: 'Add your position.',
              errorText: 'Add your position to use this rule.',
            ),
          ),
        );

        expect(find.text('Add your position.'), findsNothing);
        final style = tester
            .widget<Text>(find.text('Add your position to use this rule.'))
            .style!;
        expect(style.color, AppColors.textError);
        expect(style.fontSize, 12);
        expect(style.letterSpacing, 0.12);
      },
    );

    testWidgets(
      'the card has a line of 1.5 in the error color inside its edge',
      (tester) async {
        await tester.pumpWidget(
          cardPage(
            const RoomPlaceCard(
              title: 'a',
              subtitle: 'b',
              errorText: 'Problem.',
            ),
          ),
        );

        final box = tester.widget<DecoratedBox>(
          find
              .descendant(
                of: find.byType(RoomPlaceCard),
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        final border = (box.decoration as BoxDecoration).border! as Border;
        expect(border.top.color, AppColors.textError);
        expect(border.top.width, 1.5);
        expect(border.top.strokeAlign, BorderSide.strokeAlignInside);
      },
    );

    testWidgets('with no problem: the soft line and no border', (tester) async {
      await tester.pumpWidget(cardPage(_card()));

      final box = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(RoomPlaceCard),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect((box.decoration as BoxDecoration).border, isNull);
      expect(
        tester.widget<Text>(find.text('48.8966, 2.3184')).style!.color,
        AppColors.textSoft,
      );
    });
  });
}
