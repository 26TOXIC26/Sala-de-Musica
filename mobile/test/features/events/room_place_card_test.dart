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

  testWidgets('a line that is too long goes to a second line, and no more '
      'than two', (tester) async {
    await tester.pumpWidget(
      cardPage(_card(subtitle: 'A very long line ' * 20)),
    );

    final text = tester.widget<Text>(find.textContaining('A very long line'));
    expect(text.maxLines, 2);
    expect(text.overflow, TextOverflow.ellipsis);
    expect(tester.getSize(find.textContaining('A very long line')).height, 36);
    expect(
      tester.getSize(find.byType(RoomPlaceCard)).height,
      14 + 20 + 36 + 14,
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
}
