import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/social_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

// The numbers come from the Figma component "Social button" (`17:50835`).
// The 4 states are tested in `app_button_test.dart`.

Widget _page(Widget child) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(alignment: Alignment.topLeft, child: child),
    ),
  );
}

Widget _button(SocialProvider provider) {
  return SocialButton(provider: provider, onPressed: () {});
}

ButtonStyle _style(WidgetTester tester) {
  return tester.widget<FilledButton>(find.byType(FilledButton)).style!;
}

void main() {
  testWidgets('is 48 high and as wide as the space it has (169 in Figma)', (
    tester,
  ) async {
    await tester.pumpWidget(
      _page(SizedBox(width: 169, child: _button(SocialProvider.google))),
    );

    expect(tester.getSize(find.byType(FilledButton)), const Size(169, 48));
  });

  testWidgets('is a card with round corners of 12', (tester) async {
    await tester.pumpWidget(
      _page(SizedBox(width: 169, child: _button(SocialProvider.google))),
    );

    expect(_style(tester).backgroundColor!.resolve({}), AppColors.surfaceCard);
    final shape = _style(tester).shape!.resolve({}) as RoundedRectangleBorder;
    expect(shape.borderRadius, BorderRadius.circular(12));
  });

  testWidgets('shows the logo and the name of each service', (tester) async {
    for (final provider in SocialProvider.values) {
      await tester.pumpWidget(
        _page(SizedBox(width: 169, child: _button(provider))),
      );

      expect(find.text(provider.title), findsOneWidget);
      expect(find.byType(SvgPicture), findsOneWidget);
      // Which file the logo comes from.
      final logo = tester.widget<SvgPicture>(find.byType(SvgPicture));
      expect(logo.bytesLoader.toString(), contains(provider.logoAsset));
    }
    expect(SocialProvider.google.title, 'Google');
    // Only Google: the design has a Facebook button too, but it was dropped
    // (decision D2).
    expect(SocialProvider.values, [SocialProvider.google]);
  });

  testWidgets('the logo of Google keeps its own colors', (tester) async {
    await tester.pumpWidget(
      _page(SizedBox(width: 169, child: _button(SocialProvider.google))),
    );
    expect(
      tester.widget<SvgPicture>(find.byType(SvgPicture)).colorFilter,
      isNull,
    );
  });

  testWidgets('the name is Inter Medium 12 in the text color, 10 pixels from '
      'the logo', (tester) async {
    await tester.pumpWidget(
      _page(SizedBox(width: 169, child: _button(SocialProvider.google))),
    );

    final text = tester.widget<Text>(find.text('Google')).style!;
    expect(text.color, AppColors.textPrimary);
    expect(text.fontFamily, 'Inter');
    expect(text.fontSize, 12);
    expect(text.fontWeight, FontWeight.w500);
    expect(
      find.byWidgetPredicate((w) => w is SizedBox && w.width == 10),
      findsOneWidget,
    );
  });

  testWidgets('it is as wide as the space it has: 169 (Figma) or 350 (alone)', (
    tester,
  ) async {
    for (final width in [169.0, 350.0]) {
      await tester.pumpWidget(
        _page(SizedBox(width: width, child: _button(SocialProvider.google))),
      );

      expect(
        tester.getSize(find.byType(FilledButton)),
        Size(width, 48),
        reason: 'width $width',
      );
    }
  });

  testWidgets('the Welcome page can give it another color', (tester) async {
    await tester.pumpWidget(
      _page(
        SizedBox(
          width: 169,
          child: SocialButton(
            provider: SocialProvider.google,
            onPressed: () {},
            background: AppColors.surfaceChip,
          ),
        ),
      ),
    );

    expect(_style(tester).backgroundColor!.resolve({}), AppColors.surfaceChip);
  });
}
