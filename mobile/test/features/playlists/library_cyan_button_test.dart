import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/features/playlists/library_cyan_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The cyan button of the Library (mini phase 5.5): Figma `1:2103` (*New Playlist*) and
// `1:2292` (*Create Playlist*): 36 high, corners of 12, 8 above and under, the icon and the
// words 4 apart. *New Playlist* has 16 at the sides; *Create Playlist* has 24 and is as
// wide as the card.

Widget _button({
  double horizontalPadding = 16,
  bool expanded = false,
  VoidCallback? onPressed,
}) {
  return cardPage(
    Align(
      alignment: Alignment.topLeft,
      child: LibraryCyanButton(
        label: 'Create Playlist',
        iconAsset: 'assets/icons/user_plus_18.svg',
        iconSize: const Size(18, 12),
        horizontalPadding: horizontalPadding,
        expanded: expanded,
        onPressed: onPressed,
      ),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('LibraryCyanButton', () {
    testWidgets('is 36 high, as wide as its content, with the padding', (
      tester,
    ) async {
      await tester.pumpWidget(_button());

      final size = tester.getSize(find.byType(LibraryCyanButton));
      expect(size.height, 36);
      final icon = tester.getRect(iconNamed('user_plus_18.svg'));
      final words = tester.getRect(find.text('Create Playlist'));
      expect(icon.left, 16);
      expect(words.left - icon.right, closeTo(4, 0.001));
      // 16 after the words, too.
      expect(size.width, closeTo(words.right + 16, 0.001));
    });

    testWidgets('the padding can be 24 (Create Playlist)', (tester) async {
      await tester.pumpWidget(_button(horizontalPadding: 24));

      expect(tester.getRect(iconNamed('user_plus_18.svg')).left, 24);
    });

    testWidgets('expanded: as wide as the space, the content in the middle', (
      tester,
    ) async {
      await tester.pumpWidget(_button(horizontalPadding: 24, expanded: true));

      expect(
        tester.getRect(find.byType(LibraryCyanButton)),
        const Rect.fromLTWH(0, 0, 350, 36),
      );
      final icon = tester.getRect(iconNamed('user_plus_18.svg'));
      final words = tester.getRect(find.text('Create Playlist'));
      expect((icon.left + words.right) / 2, closeTo(175, 0.01));
      // Figma: in a card of 302 the icon starts at x 90; the words are 100 wide, so the
      // content (18 + 4 + 100) is in the middle: (302 - 122) / 2 = 90.
      expect(words.width, closeTo(100, 1.5));
      expect(icon.left, closeTo((350 - (18 + 4 + words.width)) / 2, 0.01));
    });

    testWidgets('the icon is 18 x 12 and dark; the words are Inter Semi Bold '
        '14, dark', (tester) async {
      await tester.pumpWidget(_button());

      expectSize(tester, iconNamed('user_plus_18.svg'), 18, 12);
      expect(
        iconColor(tester, 'user_plus_18.svg'),
        const ColorFilter.mode(AppColors.textOnPrimary, BlendMode.srcIn),
      );
      final style = styleOf(tester, 'Create Playlist');
      expect(style.color, AppColors.textOnPrimary);
      expect(style.fontSize, 14);
      expect(style.fontWeight, FontWeight.w600);
      expect(style.height, closeTo(20 / 14, 0.0001));
      expect(style.letterSpacing, 0.14);
      expect(tester.getRect(find.text('Create Playlist')).height, 20);
    });

    testWidgets('is cyan, corners of 12, the shadow of a floating card', (
      tester,
    ) async {
      await tester.pumpWidget(_button());

      final material = tester.widget<Material>(
        find
            .descendant(
              of: find.byType(LibraryCyanButton),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(material.color, AppColors.actionPrimary);
      expect(material.borderRadius, BorderRadius.circular(12));
      final decoration = decorationAround(tester, find.text('Create Playlist'));
      expect(decoration.boxShadow, AppShadows.floating);
      expect(decoration.borderRadius, BorderRadius.circular(12));
    });

    testWidgets('a tap calls onPressed; with none it does nothing', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(_button(onPressed: () => taps++));
      await tester.tap(find.text('Create Playlist'));
      expect(taps, 1);

      await tester.pumpWidget(_button());
      await tester.tap(find.text('Create Playlist'));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(taps, 1);
    });

    testWidgets('a screen reader hears one button with its name and its tap', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_button(onPressed: () {}));

      expect(
        tester.getSemantics(find.bySemanticsLabel('Create Playlist')),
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
