import 'dart:ui' show ImageFilter;

import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/profile/profile_avatar.dart';
import 'package:app/features/profile/profile_persona_card.dart';
import 'package:app/shared/widgets/secondary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The numbers come from "Section - Profile Persona Card" of Figma (`1:1593`):
// 350 wide, 16 inside, the picture of 96, 8, the name (30 high), then the
// buttons (40 high, 8 apart). The Figma card also has the handle and
// *Premium Member*: they are not drawn, so the card is 222 high (Figma: 274).

Widget _page(Widget card) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: 350, child: card),
      ),
    ),
  );
}

ProfilePersonaCard _card({
  String name = 'Maya Lin',
  VoidCallback? onEdit,
  VoidCallback? onPrivacy,
}) {
  return ProfilePersonaCard(name: name, onEdit: onEdit, onPrivacy: onPrivacy);
}

Finder get _cardBox => find.byWidgetPredicate(
  (widget) =>
      widget is DecoratedBox &&
      widget.decoration is BoxDecoration &&
      (widget.decoration as BoxDecoration).color == AppColors.surfaceChip,
);

void main() {
  setUpAll(loadAppFonts);

  group('the card', () {
    testWidgets('is 350 wide and 222 high', (tester) async {
      await tester.pumpWidget(_page(_card()));

      // 16 + picture 96 + 8 + name 30 + 16 + buttons 40 + 16.
      expect(
        tester.getSize(find.byType(ProfilePersonaCard)),
        const Size(350, 222),
      );
    });

    testWidgets('has the chip color, round corners of 12 and the two shadows '
        'of the cards', (tester) async {
      await tester.pumpWidget(_page(_card()));

      final decoration =
          tester.widget<DecoratedBox>(_cardBox).decoration as BoxDecoration;
      expect(decoration.color, AppColors.surfaceChip);
      expect(decoration.borderRadius, BorderRadius.circular(12));
      expect(decoration.boxShadow, AppShadows.floating);
    });

    testWidgets('the round corners cut what is inside (the glow)', (
      tester,
    ) async {
      await tester.pumpWidget(_page(_card()));

      final clip = tester.widget<ClipRRect>(
        find.descendant(
          of: find.byType(ProfilePersonaCard),
          matching: find.byType(ClipRRect),
        ),
      );
      expect(clip.borderRadius, BorderRadius.circular(12));
    });
  });

  group('the glow', () {
    testWidgets('a circle of 176, 48 out of the top and the right of the '
        'card', (tester) async {
      await tester.pumpWidget(_page(_card()));

      final glow = tester.getRect(find.byType(ImageFiltered));
      final card = tester.getRect(find.byType(ProfilePersonaCard));
      expect(glow.size, const Size(176, 176));
      expect(glow.top - card.top, -48);
      expect(glow.right - card.right, 48);
    });

    testWidgets('is blurred with a sigma of 20 (Figma blur 40), and fades away '
        'at the edge of the circle', (tester) async {
      await tester.pumpWidget(_page(_card()));

      final filtered = tester.widget<ImageFiltered>(find.byType(ImageFiltered));
      expect(
        filtered.imageFilter,
        ImageFilter.blur(sigmaX: 20, sigmaY: 20, tileMode: TileMode.decal),
      );
    });

    testWidgets(
      'has the gradient of Figma: cyan 15%, light cyan 10%, nothing',
      (tester) async {
        await tester.pumpWidget(_page(_card()));

        final circle = tester.widget<DecoratedBox>(
          find.descendant(
            of: find.byType(ImageFiltered),
            matching: find.byType(DecoratedBox),
          ),
        );
        final decoration = circle.decoration as BoxDecoration;
        expect(decoration.shape, BoxShape.circle);
        final gradient = decoration.gradient! as LinearGradient;
        expect(gradient.begin, Alignment.topLeft);
        expect(gradient.end, Alignment.bottomRight);
        expect(gradient.stops, [0, 0.5, 1]);
        expect(gradient.colors[0].a, closeTo(0.15, 0.005));
        expect(gradient.colors[1].a, closeTo(0.10, 0.005));
        expect(gradient.colors[2].a, 0);
      },
    );
  });

  group('the picture and the name', () {
    testWidgets('the picture is 96 wide, in the middle, 16 from the top', (
      tester,
    ) async {
      await tester.pumpWidget(_page(_card()));

      expect(
        tester.getRect(find.byType(ProfileAvatar)),
        const Rect.fromLTWH(127, 16, 96, 96),
      );
    });

    testWidgets('the name is 30 high, 8 under the picture, in the middle', (
      tester,
    ) async {
      await tester.pumpWidget(_page(_card()));

      final name = tester.getRect(find.text('Maya Lin'));
      expect(name.top, 16 + 96 + 8);
      expect(name.height, 30);
      expect(name.center.dx, 175);
      final style = tester.widget<Text>(find.text('Maya Lin')).style!;
      expect(style.fontFamily, AppText.titleFont);
      expect(style.fontSize, 22);
      expect(style.fontWeight, FontWeight.w600);
      expect(style.height, closeTo(30 / 22, 0.001));
      expect(style.letterSpacing, -0.22);
      expect(style.color, AppColors.textPrimary);
      expect(
        tester.widget<Text>(find.text('Maya Lin')).textAlign,
        TextAlign.center,
      );
    });

    testWidgets('a name that is too long ends with "…" on one line', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(_card(name: 'A very very very very very long display name')),
      );

      final text = tester.widget<Text>(find.textContaining('A very very'));
      expect(text.maxLines, 1);
      expect(text.overflow, TextOverflow.ellipsis);
      expect(tester.takeException(), isNull);
    });

    testWidgets('has no handle, no date of joining and no Premium label: the '
        'app has no data for them', (tester) async {
      await tester.pumpWidget(_page(_card()));

      expect(find.textContaining('@'), findsNothing);
      expect(find.textContaining('Joined'), findsNothing);
      expect(find.textContaining('Premium'), findsNothing);
    });
  });

  group('the two buttons', () {
    testWidgets('are 40 high, 8 apart, and share the 318 pixels', (
      tester,
    ) async {
      await tester.pumpWidget(_page(_card(onEdit: () {}, onPrivacy: () {})));

      final edit = tester.getRect(
        find.widgetWithText(FilledButton, 'Edit Profile'),
      );
      final privacy = tester.getRect(
        find.widgetWithText(FilledButton, 'Privacy Controls'),
      );
      // 16 + 96 + 8 + 30 + 16 = 166.
      expect(edit, const Rect.fromLTWH(16, 166, 155, 40));
      expect(privacy, const Rect.fromLTWH(179, 166, 155, 40));
    });

    testWidgets('are the compact kind of the secondary button, with the '
        'letters 0.14 apart', (tester) async {
      await tester.pumpWidget(_page(_card(onEdit: () {}, onPrivacy: () {})));

      final buttons = tester
          .widgetList<SecondaryButton>(find.byType(SecondaryButton))
          .toList();
      expect(buttons, hasLength(2));
      for (final button in buttons) {
        expect(button.kind, SecondaryButtonKind.compact);
        expect(button.letterSpacing, 0.14);
      }
    });

    testWidgets('have a pencil and a cyan shield', (tester) async {
      await tester.pumpWidget(_page(_card(onEdit: () {}, onPrivacy: () {})));

      final buttons = tester
          .widgetList<SecondaryButton>(find.byType(SecondaryButton))
          .toList();
      expect(buttons[0].iconAsset, 'assets/icons/pencil.svg');
      expect(buttons[0].iconColor, isNull, reason: 'the color of the text');
      expect(buttons[1].iconAsset, 'assets/icons/shield.svg');
      expect(buttons[1].iconColor, AppColors.accentCyan);
      expect(find.byType(SvgPicture), findsNWidgets(buttons.length + 2));
    });

    testWidgets('call what they are given', (tester) async {
      var edits = 0;
      var privacies = 0;
      await tester.pumpWidget(
        _page(_card(onEdit: () => edits++, onPrivacy: () => privacies++)),
      );

      await tester.tap(find.text('Edit Profile'));
      expect((edits, privacies), (1, 0));
      await tester.tap(find.text('Privacy Controls'));
      expect((edits, privacies), (1, 1));
    });

    testWidgets('without an action they are pale (disabled)', (tester) async {
      await tester.pumpWidget(_page(_card()));

      final buttons = tester
          .widgetList<SecondaryButton>(find.byType(SecondaryButton))
          .toList();
      expect(buttons.map((b) => b.onPressed), [isNull, isNull]);
    });
  });
}
