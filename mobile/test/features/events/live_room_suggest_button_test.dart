import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/features/events/live_room_suggest_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The button *Suggest a track* of the live room (mini phase 4.13). Figma `1:1456`: 48
// high, corners of 12, a plus of 11.7 and the words, 8 apart, in the middle.

void main() {
  setUpAll(loadAppFonts);

  testWidgets('is as wide as the space it has and 48 high', (tester) async {
    await tester.pumpWidget(cardPage(const LiveRoomSuggestButton()));

    expect(
      tester.getRect(find.byType(LiveRoomSuggestButton)),
      const Rect.fromLTWH(0, 0, 350, 48),
    );
  });

  testWidgets('is cyan with corners of 12 and the light shadow', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(const LiveRoomSuggestButton()));

    final material = tester.widget<Material>(
      find
          .descendant(
            of: find.byType(LiveRoomSuggestButton),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(material.color, AppColors.actionPrimary);
    expect(material.borderRadius, BorderRadius.circular(12));
    expect(
      decorationAround(tester, find.byType(InkWell)).boxShadow,
      AppShadows.subtle,
    );
  });

  testWidgets('the plus and the words are in the middle, 8 apart', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(const LiveRoomSuggestButton()));

    final plus = tester.getRect(iconNamed('plus_12.svg'));
    final words = tester.getRect(find.text('Suggest a track'));
    expect(plus.size.width, closeTo(11.6667, 0.001));
    expect(words.left - plus.right, closeTo(8, 0.001));
    expect((plus.left + words.right) / 2, closeTo(175, 0.01));
    expect(words.height, 20);
    expect(tester.getCenter(find.text('Suggest a track')).dy, 24);
    expect(
      iconColor(tester, 'plus_12.svg'),
      const ColorFilter.mode(AppColors.textOnPrimary, BlendMode.srcIn),
    );
  });

  testWidgets(
    'the words are Inter SemiBold 14, a line of 20, tracking 0.14, in the '
    'page color',
    (tester) async {
      await tester.pumpWidget(cardPage(const LiveRoomSuggestButton()));

      final style = styleOf(tester, 'Suggest a track');
      expect(style.fontWeight, FontWeight.w600);
      expect(style.fontSize, 14);
      expect(style.height, closeTo(20 / 14, 0.001));
      expect(style.letterSpacing, 0.14);
      expect(style.color, AppColors.textOnPrimary);
    },
  );

  testWidgets('a tap calls onPressed; with none a tap does nothing', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      cardPage(LiveRoomSuggestButton(onPressed: () => taps++)),
    );
    await tester.tap(find.text('Suggest a track'));
    expect(taps, 1);

    await tester.pumpWidget(cardPage(const LiveRoomSuggestButton()));
    await tester.tap(find.text('Suggest a track'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a screen reader hears one button that is enabled', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(cardPage(const LiveRoomSuggestButton()));

    final node = tester.getSemantics(find.bySemanticsLabel('Suggest a track'));
    expect(node.flagsCollection.isButton, isTrue);
    expect(node.flagsCollection.isEnabled.toBoolOrNull(), isTrue);
    handle.dispose();
  });
}
