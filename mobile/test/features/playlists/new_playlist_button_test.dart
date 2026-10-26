import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/features/playlists/new_playlist_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The cyan button *New Playlist* of the Library (mini phase 5.4). The numbers come from
// the Figma frame "Music Room — Playlists Library" (`1:2093`), button `1:2103`: 36 high,
// 131.5 wide, corners of 12, 16 at the sides and 8 above and under, a plus of 10.5, 4
// between the plus and the words.

Widget _button({VoidCallback? onPressed}) {
  return cardPage(
    Align(
      alignment: Alignment.topLeft,
      child: NewPlaylistButton(onPressed: onPressed),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('NewPlaylistButton', () {
    testWidgets('is 36 high and about 131.5 wide', (tester) async {
      await tester.pumpWidget(_button());

      final size = tester.getSize(find.byType(NewPlaylistButton));
      expect(size.height, 36);
      // The width depends on the font: the words are 85 wide in Figma.
      expect(size.width, closeTo(131.5, 1.5));
    });

    testWidgets('the plus is 10.5, 16 from the edge; the words are 4 after', (
      tester,
    ) async {
      await tester.pumpWidget(_button());

      final plus = tester.getRect(iconNamed('plus_11.svg'));
      expect(plus.left, 16);
      expect(plus.width, closeTo(10.5, 0.001));
      expect(plus.height, closeTo(10.5, 0.001));
      expect(plus.center.dy, closeTo(18, 0.001));
      final words = tester.getRect(find.text('New Playlist'));
      expect(words.left - plus.right, closeTo(4, 0.001));
      expect(words.height, 20);
    });

    testWidgets('the words and the plus are in the page color (dark on cyan)', (
      tester,
    ) async {
      await tester.pumpWidget(_button());

      final style = styleOf(tester, 'New Playlist');
      expect(style.color, AppColors.textOnPrimary);
      expect(style.fontSize, 14);
      expect(style.fontWeight, FontWeight.w600);
      expect(style.height, closeTo(20 / 14, 0.0001));
      expect(style.letterSpacing, 0.14);
      expect(
        iconColor(tester, 'plus_11.svg'),
        const ColorFilter.mode(AppColors.textOnPrimary, BlendMode.srcIn),
      );
    });

    testWidgets(
      'is cyan, with corners of 12 and the shadow of a floating card',
      (tester) async {
        await tester.pumpWidget(_button());

        final material = tester.widget<Material>(
          find
              .descendant(
                of: find.byType(NewPlaylistButton),
                matching: find.byType(Material),
              )
              .first,
        );
        expect(material.color, AppColors.actionPrimary);
        expect(material.borderRadius, BorderRadius.circular(12));
        final decoration = decorationAround(tester, find.text('New Playlist'));
        expect(decoration.boxShadow, AppShadows.floating);
        expect(decoration.borderRadius, BorderRadius.circular(12));
      },
    );

    testWidgets('a tap calls onPressed; with none, a tap does nothing', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(_button(onPressed: () => taps++));
      await tester.tap(find.text('New Playlist'));
      expect(taps, 1);

      await tester.pumpWidget(_button());
      await tester.tap(find.text('New Playlist'));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(taps, 1);
    });

    testWidgets('a screen reader hears one button, New Playlist', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_button(onPressed: () {}));

      expect(find.bySemanticsLabel('New Playlist'), findsOneWidget);
      expect(
        tester.getSemantics(find.bySemanticsLabel('New Playlist')),
        isSemantics(
          isButton: true,
          hasTapAction: true,
          hasEnabledState: true,
          isEnabled: true,
        ),
      );
      handle.dispose();
    });
  });
}
