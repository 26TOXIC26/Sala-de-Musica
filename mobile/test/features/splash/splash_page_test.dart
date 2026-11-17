import 'dart:io';
import 'dart:ui' show ImageFilter;

import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/splash/splash_page.dart';
import 'package:app/shared/widgets/app_image.dart';
import 'package:app/shared/widgets/logo_mark.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The splash page (mini phase 1.14). The numbers come from the frame "Music
// Room — Splash" (`17:48873`) of Figma: 390 x 844, and everything in the middle.

/// Shows the splash page alone, in a window of 390 x 844.
Future<void> _openSplash(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(theme: AppTheme.dark, home: const SplashPage()),
  );
}

/// The cyan piece of the loading bar: the only box of 78 x 2.
Finder get _bar {
  return find.byWidgetPredicate(
    (widget) => widget is SizedBox && widget.width == 78 && widget.height == 2,
  );
}

/// The track of the loading bar: the only box of 120 x 2.
Finder get _track {
  return find.byWidgetPredicate(
    (widget) => widget is SizedBox && widget.width == 120 && widget.height == 2,
  );
}

Finder get _name => find.text('Sala de Musica');
Finder get _tagline => find.text('Music sounds better together.');

/// The color that a [DecoratedBox] around [finder] paints.
Color? _fill(WidgetTester tester, Finder finder) {
  final box = tester.widget<DecoratedBox>(
    find.ancestor(of: finder, matching: find.byType(DecoratedBox)).first,
  );
  return (box.decoration as BoxDecoration).color;
}

void main() {
  setUpAll(loadAppFonts);

  group('the layout (Figma, 390 x 844)', () {
    testWidgets('the logo tile is 64 x 64, in the middle', (tester) async {
      await _openSplash(tester);

      final tile = tester.getRect(find.byType(LogoMark));
      expect(tile.left, closeTo(163, 0.01));
      expect(tile.top, closeTo(339.5, 0.01));
      expect(tile.size, const Size(64, 64));
    });

    testWidgets('the logo tile has corners of 18 and a thin line', (
      tester,
    ) async {
      await _openSplash(tester);

      final clip = tester.widget<ClipRRect>(
        find.descendant(
          of: find.byType(LogoMark),
          matching: find.byType(ClipRRect),
        ),
      );
      expect(clip.borderRadius, BorderRadius.circular(18));
      final line = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.byType(LogoMark),
          matching: find.byType(DecoratedBox),
        ),
      );
      expect(line.position, DecorationPosition.foreground);
      expect(
        (line.decoration as BoxDecoration).border,
        Border.all(color: AppColors.borderSubtle),
      );
    });

    testWidgets('the logo is the headphones and the S of the app, from the '
        'assets', (tester) async {
      await _openSplash(tester);

      final image = tester.widget<AppImage>(find.byType(AppImage));
      expect(
        image.image,
        const ResizeImage(
          AssetImage('assets/images/logo_mark.png'),
          width: 192,
        ),
      );
      expect(File('assets/images/logo_mark.png').existsSync(), isTrue);
    });

    testWidgets('the name is 22 px under the tile, 35 px high, with its dot', (
      tester,
    ) async {
      await _openSplash(tester);

      final name = tester.getRect(_name);
      expect(name.top, closeTo(339.5 + 64 + 22, 0.01));
      expect(name.height, closeTo(35, 0.01));
      // The text is 188 wide (Sala de Musica; Figma has 158 for Music Room). The whole
      // name, with the gap of 7 and the dot of 7, is 202 wide, in the middle of the
      // screen. We accept 2 pixels, like for the other pages.
      expect(name.width, closeTo(188, 2));
      expect(name.left, closeTo(94, 2));

      final dot = tester.getRect(
        find.byWidgetPredicate(
          (widget) =>
              widget is SizedBox && widget.width == 7 && widget.height == 7,
        ),
      );
      expect(dot.size, const Size(7, 7));
      expect(dot.left, closeTo(name.right + 7, 0.01));
      // The dot is in the middle of the height of the name.
      expect(dot.center.dy, closeTo(name.center.dy, 0.01));
      expect(
        _fill(
          tester,
          find.byWidgetPredicate(
            (widget) =>
                widget is SizedBox && widget.width == 7 && widget.height == 7,
          ),
        ),
        AppColors.statusSuccess,
      );
    });

    testWidgets('the tagline is 22 px under the name, in the middle', (
      tester,
    ) async {
      await _openSplash(tester);

      final tagline = tester.getRect(_tagline);
      expect(tagline.top, closeTo(339.5 + 143, 0.01));
      expect(tagline.height, closeTo(22, 0.01));
      expect(tagline.center.dx, closeTo(195, 0.01));
    });

    testWidgets(
      'the 4 parts together are 165 high, in the middle of the screen',
      (tester) async {
        await _openSplash(tester);

        final top = tester.getRect(find.byType(LogoMark)).top;
        final bottom = tester.getRect(_tagline).bottom;
        expect(bottom - top, closeTo(165, 0.01));
        expect((top + bottom) / 2, closeTo(844 / 2, 0.01));
      },
    );

    testWidgets('the loading bar is 120 x 2, 52 px above the bottom edge', (
      tester,
    ) async {
      await _openSplash(tester);

      final track = tester.getRect(_track);
      expect(track.left, closeTo(135, 0.01));
      expect(track.top, closeTo(790, 0.01));
      expect(track.size, const Size(120, 2));
      expect(844 - track.bottom, closeTo(52, 0.01));
    });

    testWidgets('the glow is a circle of 240, 32 px above the middle', (
      tester,
    ) async {
      await _openSplash(tester);

      final glow = tester.getRect(find.byType(ImageFiltered));
      expect(glow.size, const Size(240, 240));
      expect(glow.center.dx, closeTo(195, 0.01));
      expect(glow.center.dy, closeTo(390, 0.01));
    });
  });

  group('the look (Figma colors and text)', () {
    testWidgets('the page is the dark page color', (tester) async {
      await _openSplash(tester);

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      // The theme gives it (`backgroundPage`); the splash does not paint another.
      expect(scaffold.backgroundColor, isNull);
      expect(
        Theme.of(tester.element(find.byType(Scaffold))).scaffoldBackgroundColor,
        AppColors.backgroundPage,
      );
    });

    testWidgets('the name: Title/28 with a tracking of -0.7', (tester) async {
      await _openSplash(tester);

      final style = tester.widget<Text>(_name).style!;
      expect(style.fontFamily, AppText.titleFont);
      expect(style.fontWeight, FontWeight.w600);
      expect(style.fontSize, 28);
      expect(style.letterSpacing, -0.7);
      expect(style.color, AppColors.textPrimary);
    });

    testWidgets('the tagline: Body/14/Regular in the soft text color', (
      tester,
    ) async {
      await _openSplash(tester);

      final style = tester.widget<Text>(_tagline).style!;
      expect(style.fontFamily, AppText.bodyFont);
      expect(style.fontWeight, FontWeight.w400);
      expect(style.fontSize, 14);
      expect(style.color, AppColors.textSoft);
      expect(tester.widget<Text>(_tagline).textAlign, TextAlign.center);
    });

    testWidgets('the glow is the cyan tint, blurred', (tester) async {
      await _openSplash(tester);

      final circle = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(ImageFiltered),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final decoration = circle.decoration as BoxDecoration;
      expect(decoration.shape, BoxShape.circle);
      expect(decoration.color, AppColors.surfaceTealTint);
      // Figma's blur of 70 is a sigma of 35 (see `AppShadows`).
      expect(
        tester.widget<ImageFiltered>(find.byType(ImageFiltered)).imageFilter,
        ImageFilter.blur(sigmaX: 35, sigmaY: 35, tileMode: TileMode.decal),
      );
    });

    testWidgets('the bar: a raised track and a cyan piece, both round', (
      tester,
    ) async {
      await _openSplash(tester);

      expect(_fill(tester, _bar), AppColors.actionPrimary);
      final track = tester.widget<DecoratedBox>(
        find.descendant(of: _track, matching: find.byType(DecoratedBox)).first,
      );
      expect(
        (track.decoration as BoxDecoration).color,
        AppColors.surfaceRaised,
      );
      expect(
        (track.decoration as BoxDecoration).borderRadius,
        BorderRadius.circular(999),
      );
    });

    testWidgets('a screen reader hears that the app is loading', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _openSplash(tester);

      expect(find.bySemanticsLabel('Loading'), findsOneWidget);
      semantics.dispose();
    });
  });

  group('the loading bar moves', () {
    /// The place of the left end of the piece, in the window.
    double left(WidgetTester tester) => tester.getRect(_bar).left;

    testWidgets('it starts at the left end, where Figma draws it', (
      tester,
    ) async {
      await _openSplash(tester);

      expect(tester.getRect(_bar).size, const Size(78, 2));
      expect(left(tester), closeTo(135, 0.01));
    });

    testWidgets('it goes to the right end, comes back, and goes on', (
      tester,
    ) async {
      await _openSplash(tester);

      // The track is 120 wide and the piece 78, so the piece moves by 42.
      await tester.pump(const Duration(milliseconds: 600));
      expect(left(tester), closeTo(135 + 21, 0.5)); // half way

      await tester.pump(const Duration(milliseconds: 600));
      expect(left(tester), closeTo(135 + 42, 0.01)); // the right end

      await tester.pump(const Duration(milliseconds: 1200));
      expect(left(tester), closeTo(135, 0.01)); // back at the left end

      // The piece never leaves the track.
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        final piece = tester.getRect(_bar);
        final track = tester.getRect(_track);
        expect(piece.left, greaterThanOrEqualTo(track.left - 0.01));
        expect(piece.right, lessThanOrEqualTo(track.right + 0.01));
      }
    });

    testWidgets('a person who turned the animations off sees it still', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await _openSplash(tester);

      await tester.pump(const Duration(milliseconds: 700));
      expect(left(tester), closeTo(135, 0.01));
      // And nothing asks for new frames, so `pumpAndSettle` can finish.
      await tester.pumpAndSettle();
    });
  });
}
