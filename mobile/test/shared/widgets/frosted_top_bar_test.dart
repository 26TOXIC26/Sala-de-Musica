import 'dart:ui';

import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/frosted_top_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_my_profile.dart';
import '../../helpers/load_fonts.dart';

// The top bar that a page scrolls under (Now Playing and Create Room). The numbers come
// from the header of Figma `1:2080` and `1:1342`: 390 x 64.

Widget _page(Widget bar) {
  return ProviderScope(
    // The button *Profile* shows the picture of the user: it reads the profile.
    overrides: noProfile,
    child: MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: Stack(
          children: [Positioned(top: 0, left: 0, right: 0, child: bar)],
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('is 64 high and as wide as the screen', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _page(FrostedTopBar(title: 'Create Room', onClose: () {})),
    );

    expect(
      tester.getRect(find.byType(FrostedTopBar)),
      const Rect.fromLTWH(0, 0, 390, 64),
    );
  });

  testWidgets(
    'SALA DE MUSICA and the title are in the middle, the title in Plus '
    'Jakarta SemiBold 18 with a line of 24',
    (tester) async {
      tester.view.physicalSize = const Size(390, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _page(FrostedTopBar(title: 'Create Room', onClose: () {})),
      );

      expect(tester.getCenter(find.text('SALA DE MUSICA')).dx, 195);
      final title = tester.getRect(find.text('Create Room'));
      expect(title.center.dx, 195);
      expect(title.height, 24);
      final style = tester.widget<Text>(find.text('Create Room')).style!;
      expect(style.fontFamily, AppText.titleFont);
      expect(style.fontSize, 18);
      expect(style.height, closeTo(24 / 18, 0.001));
      expect(style.letterSpacing, -0.09);
    },
  );

  testWidgets('the arrow on the left points down, in a button of 44 at '
      '(20, 10); a tap calls onClose', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    var closes = 0;
    await tester.pumpWidget(
      _page(FrostedTopBar(title: 'Create Room', onClose: () => closes++)),
    );

    final picture = tester.widget<SvgPicture>(find.byType(SvgPicture));
    expect(
      (picture.bytesLoader as SvgAssetLoader).assetName,
      'assets/icons/chevron_down.svg',
    );
    expect(
      tester.getRect(find.byTooltip('Close')),
      const Rect.fromLTWH(20, 10, 44, 44),
    );
    await tester.tap(find.byTooltip('Close'));
    expect(closes, 1);
  });

  testWidgets('the profile button is on the right, only when onProfile is '
      'given', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _page(FrostedTopBar(title: 'Create Room', onClose: () {})),
    );
    expect(find.byTooltip('Profile'), findsNothing);

    var taps = 0;
    await tester.pumpWidget(
      _page(
        FrostedTopBar(
          title: 'Create Room',
          onClose: () {},
          onProfile: () => taps++,
        ),
      ),
    );
    expect(
      tester.getRect(find.byTooltip('Profile')),
      const Rect.fromLTWH(326, 10, 44, 44),
    );
    await tester.tap(find.byTooltip('Profile'));
    expect(taps, 1);
  });

  testWidgets('it is the page color at 85 percent over a blur of 12, with the '
      'shadow of a header', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _page(FrostedTopBar(title: 'Create Room', onClose: () {})),
    );

    final filter = tester.widget<BackdropFilter>(find.byType(BackdropFilter));
    expect(filter.filter, ImageFilter.blur(sigmaX: 12, sigmaY: 12));
    final color = tester.widget<ColoredBox>(
      find
          .descendant(
            of: find.byType(BackdropFilter),
            matching: find.byType(ColoredBox),
          )
          .first,
    );
    expect(color.color, AppColors.backgroundPage.withValues(alpha: 0.85));
    final box = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byType(FrostedTopBar),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    expect(
      (box.decoration as BoxDecoration).boxShadow,
      AppShadows.playerHeader,
    );
  });

  testWidgets('the notch of a phone pushes the bar down: the bar is 64 + the '
      'notch high', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1.0;
    tester.view.padding = const FakeViewPadding(top: 47);
    addTearDown(tester.view.reset);
    addTearDown(tester.view.resetPadding);
    await tester.pumpWidget(
      _page(FrostedTopBar(title: 'Create Room', onClose: () {})),
    );

    expect(tester.getSize(find.byType(FrostedTopBar)).height, 64 + 47);
  });

  testWidgets('the home bar of a phone does not make the bar higher: only the '
      'notch counts', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1.0;
    tester.view.padding = const FakeViewPadding(bottom: 34);
    addTearDown(tester.view.reset);
    addTearDown(tester.view.resetPadding);
    await tester.pumpWidget(
      _page(FrostedTopBar(title: 'Create Room', onClose: () {})),
    );

    expect(tester.getSize(find.byType(FrostedTopBar)).height, 64);
  });
}
