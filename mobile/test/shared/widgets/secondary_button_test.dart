import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/secondary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

// The numbers come from the Figma component "Secondary button"
// (`17:50782`). The 4 states are tested in `app_button_test.dart`.

Widget _page(Widget button) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 350),
          child: button,
        ),
      ),
    ),
  );
}

ButtonStyle _style(WidgetTester tester) {
  return tester.widget<FilledButton>(find.byType(FilledButton)).style!;
}

RoundedRectangleBorder _shape(WidgetTester tester) {
  return _style(tester).shape!.resolve({}) as RoundedRectangleBorder;
}

TextStyle _textStyle(WidgetTester tester, String label) {
  return tester.widget<Text>(find.text(label)).style!;
}

/// Checks the size, the colors and the text of one kind of button.
void _expectLook(
  WidgetTester tester, {
  required String label,
  required Size size,
  required double radius,
  required Color background,
  required Color textColor,
  required double fontSize,
  required FontWeight weight,
  Color? border,
}) {
  expect(tester.getSize(find.byType(FilledButton)), size);
  expect(_shape(tester).borderRadius, BorderRadius.circular(radius));
  expect(_style(tester).backgroundColor!.resolve({}), background);

  final side = _shape(tester).side;
  if (border == null) {
    expect(side, BorderSide.none);
  } else {
    expect(side.color, border);
    expect(side.width, 1);
    // Inside the edge, like the "inside" line of Figma.
    expect(side.strokeAlign, BorderSide.strokeAlignInside);
  }

  final text = _textStyle(tester, label);
  expect(text.color, textColor);
  expect(text.fontFamily, 'Inter');
  expect(text.fontSize, fontSize);
  expect(text.fontWeight, weight);
  expect(text.height! * text.fontSize!, closeTo(20, 0.001));
}

void main() {
  testWidgets('chip: a small dark pill, text Body/12/Medium — 20', (
    tester,
  ) async {
    await tester.pumpWidget(
      _page(SecondaryButton(label: 'Reject', onPressed: () {})),
    );

    // Small: as wide as the text plus 12 on each side.
    final textWidth = tester.getSize(find.text('Reject')).width;
    _expectLook(
      tester,
      label: 'Reject',
      size: Size(textWidth + 24, 32),
      radius: 999,
      background: AppColors.surfaceChip,
      textColor: AppColors.textPrimary,
      fontSize: 12,
      weight: FontWeight.w500,
    );
  });

  testWidgets('outline: a small pill with a cyan line, text Semi Bold', (
    tester,
  ) async {
    await tester.pumpWidget(
      _page(
        SecondaryButton(
          kind: SecondaryButtonKind.outline,
          label: 'Follow',
          onPressed: () {},
        ),
      ),
    );

    final textWidth = tester.getSize(find.text('Follow')).width;
    _expectLook(
      tester,
      label: 'Follow',
      size: Size(textWidth + 24, 32),
      radius: 999,
      // See-through, so the page shows inside the line.
      background: AppColors.surfaceTransparent,
      textColor: AppColors.actionPrimary,
      fontSize: 12,
      weight: FontWeight.w600,
      border: AppColors.actionPrimary,
    );
  });

  testWidgets('danger: a big button with a line and text in the error color', (
    tester,
  ) async {
    await tester.pumpWidget(
      _page(
        SecondaryButton(
          kind: SecondaryButtonKind.danger,
          label: 'Log out',
          iconAsset: 'assets/icons/log_out.svg',
          onPressed: () {},
        ),
      ),
    );

    _expectLook(
      tester,
      label: 'Log out',
      size: const Size(350, 52),
      radius: 14,
      background: AppColors.surfaceTransparent,
      textColor: AppColors.textError,
      fontSize: 14,
      weight: FontWeight.w600,
      border: AppColors.textError,
    );
    // The icon has the color of the text.
    expect(
      tester.widget<SvgPicture>(find.byType(SvgPicture)).colorFilter,
      const ColorFilter.mode(AppColors.textError, BlendMode.srcIn),
    );
  });

  testWidgets('card: a big button like a card, 50 pixels high', (tester) async {
    await tester.pumpWidget(
      _page(
        SecondaryButton(
          kind: SecondaryButtonKind.card,
          label: 'Change server address',
          onPressed: () {},
        ),
      ),
    );

    _expectLook(
      tester,
      label: 'Change server address',
      // Figma: this one is 50 high, the other big buttons are 52.
      size: const Size(350, 50),
      radius: 14,
      background: AppColors.surfaceCard,
      textColor: AppColors.textPrimary,
      fontSize: 14,
      weight: FontWeight.w500,
    );
  });

  testWidgets(
    'compact: 40 high, round corners of 8, a light shadow, as wide as '
    'the space it has',
    (tester) async {
      await tester.pumpWidget(
        _page(
          SecondaryButton(
            kind: SecondaryButtonKind.compact,
            label: 'Edit Profile',
            onPressed: () {},
          ),
        ),
      );

      _expectLook(
        tester,
        label: 'Edit Profile',
        size: const Size(350, 40),
        radius: 8,
        background: AppColors.surfaceCard,
        textColor: AppColors.textPrimary,
        fontSize: 14,
        weight: FontWeight.w600,
      );
      // Figma: Body/14/Semi Bold — 20.
      expect(
        _textStyle(tester, 'Edit Profile').height,
        closeTo(20 / 14, 0.001),
      );
      // The light shadow of the Profile buttons (`0 1 2` at 5%).
      final shadowBox = tester.widget<DecoratedBox>(
        find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.decoration is BoxDecoration &&
              ((widget.decoration as BoxDecoration).boxShadow?.isNotEmpty ??
                  false),
        ),
      );
      final shadow = (shadowBox.decoration as BoxDecoration).boxShadow!.single;
      expect(shadow.offset, const Offset(0, 1));
      expect(shadow.color.a, closeTo(0.05, 0.005));
    },
  );

  testWidgets('the default kind is the chip', (tester) async {
    await tester.pumpWidget(
      _page(SecondaryButton(label: 'Reject', onPressed: () {})),
    );

    expect(_style(tester).backgroundColor!.resolve({}), AppColors.surfaceChip);
  });

  testWidgets('the icon can have its own color and a gap of 8 (Welcome page)', (
    tester,
  ) async {
    await tester.pumpWidget(
      _page(
        SecondaryButton(
          kind: SecondaryButtonKind.card,
          label: 'Log in with Email',
          iconAsset: 'assets/icons/envelope.svg',
          iconColor: AppColors.textSoft,
          gap: 8,
          onPressed: () {},
        ),
      ),
    );

    final icon = tester.getRect(find.byType(SvgPicture));
    final text = tester.getRect(find.text('Log in with Email'));
    expect(text.left - icon.right, closeTo(8, 0.01));
    final filter = tester
        .widget<SvgPicture>(find.byType(SvgPicture))
        .colorFilter;
    expect(filter, ColorFilter.mode(AppColors.textSoft, BlendMode.srcIn));
  });

  testWidgets('the letters can be a little apart (Welcome page)', (
    tester,
  ) async {
    await tester.pumpWidget(
      _page(
        SecondaryButton(
          kind: SecondaryButtonKind.card,
          label: 'Log in with Email',
          letterSpacing: 0.14,
          onPressed: () {},
        ),
      ),
    );

    expect(_textStyle(tester, 'Log in with Email').letterSpacing, 0.14);
  });

  testWidgets('without an icon color the icon has the color of the text', (
    tester,
  ) async {
    await tester.pumpWidget(
      _page(
        SecondaryButton(
          kind: SecondaryButtonKind.card,
          label: 'Log in with Email',
          iconAsset: 'assets/icons/envelope.svg',
          onPressed: () {},
        ),
      ),
    );

    final filter = tester
        .widget<SvgPicture>(find.byType(SvgPicture))
        .colorFilter;
    expect(filter, ColorFilter.mode(AppColors.textPrimary, BlendMode.srcIn));
    final icon = tester.getRect(find.byType(SvgPicture));
    final text = tester.getRect(find.text('Log in with Email'));
    expect(text.left - icon.right, closeTo(6, 0.01));
  });
}
