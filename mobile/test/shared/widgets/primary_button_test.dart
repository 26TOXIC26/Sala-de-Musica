import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/app_button.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

// The numbers come from the Figma component "Primary button"
// (`17:50727`). The 4 states are tested in `app_button_test.dart`.

/// Puts the button in a page, in a box that is at most 350 pixels wide (the
/// content of a phone page in Figma). A big button fills the box, a small one
/// is as wide as its text.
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

/// The glow behind the button: a box with a shadow.
Finder _glow() {
  return find.byWidgetPredicate((widget) {
    if (widget is! DecoratedBox) return false;
    final decoration = widget.decoration;
    return decoration is BoxDecoration &&
        (decoration.boxShadow?.isNotEmpty ?? false);
  });
}

void main() {
  group('large', () {
    testWidgets('is 52 high and as wide as the space it has', (tester) async {
      await tester.pumpWidget(
        _page(PrimaryButton(label: 'Create account', onPressed: () {})),
      );

      expect(tester.getSize(find.byType(FilledButton)), const Size(350, 52));
    });

    testWidgets('has round corners of 14 and no line', (tester) async {
      await tester.pumpWidget(
        _page(PrimaryButton(label: 'Create account', onPressed: () {})),
      );

      final shape = _shape(tester);
      expect(shape.borderRadius, BorderRadius.circular(14));
      expect(shape.side, BorderSide.none);
    });

    testWidgets('is cyan with dark text: Body/14/Semi Bold — 20', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(PrimaryButton(label: 'Create account', onPressed: () {})),
      );

      expect(
        _style(tester).backgroundColor!.resolve({}),
        AppColors.actionPrimary,
      );
      final text = _textStyle(tester, 'Create account');
      expect(text.color, AppColors.textOnPrimary);
      expect(text.fontFamily, 'Inter');
      expect(text.fontSize, 14);
      expect(text.fontWeight, FontWeight.w600);
      expect(text.height! * text.fontSize!, closeTo(20, 0.001));
    });

    testWidgets('has the cyan glow: 0 5 14 in the color teal-glow', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(PrimaryButton(label: 'Create account', onPressed: () {})),
      );

      final box = tester.widget<DecoratedBox>(_glow());
      final shadow = (box.decoration as BoxDecoration).boxShadow!.single;
      expect(shadow.color, AppColors.effectTealGlow);
      expect(shadow.offset, const Offset(0, 5));
      // Figma blur 14 is a sigma of 7 (see `AppShadows`).
      expect(shadow.blurSigma, closeTo(7, 0.01));
    });
  });

  group('small', () {
    testWidgets('is 32 high and as wide as its text plus 12 on each side', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(
          PrimaryButton(
            label: 'Accept',
            size: AppButtonSize.small,
            onPressed: () {},
          ),
        ),
      );

      final size = tester.getSize(find.byType(FilledButton));
      expect(size.height, 32);
      expect(size.width, tester.getSize(find.text('Accept')).width + 24);
    });

    testWidgets('is a pill, with no glow', (tester) async {
      await tester.pumpWidget(
        _page(
          PrimaryButton(
            label: 'Accept',
            size: AppButtonSize.small,
            onPressed: () {},
          ),
        ),
      );

      expect(_shape(tester).borderRadius, BorderRadius.circular(999));
      expect(_glow(), findsNothing);
    });

    testWidgets('has the text Body/12/Semi Bold — 20', (tester) async {
      await tester.pumpWidget(
        _page(
          PrimaryButton(
            label: 'Accept',
            size: AppButtonSize.small,
            onPressed: () {},
          ),
        ),
      );

      final text = _textStyle(tester, 'Accept');
      expect(text.color, AppColors.textOnPrimary);
      expect(text.fontSize, 12);
      expect(text.fontWeight, FontWeight.w600);
      expect(text.height! * text.fontSize!, closeTo(20, 0.001));
    });
  });

  group('icon', () {
    testWidgets(
      'is on the left of the text, 6 pixels away, in the text color',
      (tester) async {
        await tester.pumpWidget(
          _page(
            PrimaryButton(
              label: 'Invite a friend',
              iconAsset: 'assets/icons/user_round_plus.svg',
              onPressed: () {},
            ),
          ),
        );

        final icon = find.byType(SvgPicture);
        expect(icon, findsOneWidget);
        expect(
          tester.getTopLeft(icon).dx,
          lessThan(tester.getTopLeft(find.text('Invite a friend')).dx),
        );
        expect(
          tester.widget<SvgPicture>(icon).colorFilter,
          const ColorFilter.mode(AppColors.textOnPrimary, BlendMode.srcIn),
        );
        // The gap between the icon and the text.
        expect(
          find.byWidgetPredicate((w) => w is SizedBox && w.width == 6),
          findsOneWidget,
        );
      },
    );

    testWidgets('there is no icon when we do not ask for one', (tester) async {
      await tester.pumpWidget(
        _page(PrimaryButton(label: 'Create account', onPressed: () {})),
      );

      expect(find.byType(SvgPicture), findsNothing);
    });
  });

  testWidgets('the gap between the icon and the text can be 8 (Welcome page)', (
    tester,
  ) async {
    await tester.pumpWidget(
      _page(
        PrimaryButton(
          label: 'Create account',
          iconAsset: 'assets/icons/music_note.svg',
          gap: 8,
          onPressed: () {},
        ),
      ),
    );

    final icon = tester.getRect(find.byType(SvgPicture));
    final text = tester.getRect(find.text('Create account'));
    expect(text.left - icon.right, closeTo(8, 0.01));
  });

  testWidgets('the letters can be a little apart (Welcome page)', (
    tester,
  ) async {
    await tester.pumpWidget(
      _page(
        PrimaryButton(
          label: 'Create account',
          letterSpacing: 0.35,
          onPressed: () {},
        ),
      ),
    );

    expect(_textStyle(tester, 'Create account').letterSpacing, 0.35);
  });

  testWidgets('the gap is 6 by default (Figma component)', (tester) async {
    await tester.pumpWidget(
      _page(
        PrimaryButton(
          label: 'Create account',
          iconAsset: 'assets/icons/music_note.svg',
          onPressed: () {},
        ),
      ),
    );

    final icon = tester.getRect(find.byType(SvgPicture));
    final text = tester.getRect(find.text('Create account'));
    expect(text.left - icon.right, closeTo(6, 0.01));
  });
}
