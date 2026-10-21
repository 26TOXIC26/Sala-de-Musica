import 'dart:io';
import 'dart:ui' show ImageFilter;

import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/features/auth/login_page.dart';
import 'package:app/features/auth/register_page.dart';
import 'package:app/features/welcome/welcome_hero.dart';
import 'package:app/features/welcome/welcome_teaser_card.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:app/shared/widgets/secondary_button.dart';
import 'package:app/shared/widgets/social_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The Welcome page (mini phase 1.17). The numbers come from the frame "Music
// Room — Welcome & Auth" of Figma (`1:2487`): 390 wide and 929.5 high, with 20
// pixels on each side. Every number below is a position or a size in that frame.

Finder get _heading =>
    find.text('Music sounds better\ntogether.', findRichText: true);
Finder get _copy => find.textContaining('Democratic listening sessions');
Finder get _terms => find.textContaining('By continuing', findRichText: true);

/// Opens the page in a window of 390 x 930 (the frame is 929.5 high).
Future<GoRouter> _openWelcome(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 930);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  return pumpApp(tester, location: AppRoutes.welcome);
}

/// Checks the box of a widget. A number that is `null` is not checked.
void _expectBox(
  String name,
  Rect box, {
  double? left,
  double? top,
  double? width,
  double? height,
  double within = 0.01,
}) {
  if (left != null) {
    expect(box.left, closeTo(left, within), reason: '$name: left');
  }
  if (top != null) {
    expect(box.top, closeTo(top, within), reason: '$name: top');
  }
  if (width != null) {
    expect(box.width, closeTo(width, within), reason: '$name: width');
  }
  if (height != null) {
    expect(box.height, closeTo(height, within), reason: '$name: height');
  }
}

/// An SVG picture of the app, by its file.
Finder _icon(String asset) {
  return find.byWidgetPredicate(
    (widget) =>
        widget is SvgPicture &&
        widget.bytesLoader is SvgAssetLoader &&
        (widget.bytesLoader as SvgAssetLoader).assetName == asset,
  );
}

/// A picture of the app (a photo), by its file.
Finder _photo(String asset) {
  return find.byWidgetPredicate(
    (widget) =>
        widget is Image &&
        widget.image is AssetImage &&
        (widget.image as AssetImage).assetName == asset,
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('the picture card (Figma 1:2497)', () {
    testWidgets('is 350 x 320 at the top of the page', (tester) async {
      await _openWelcome(tester);

      _expectBox(
        'hero',
        tester.getRect(find.byType(WelcomeHero)),
        left: 20,
        top: 0,
        width: 350,
        height: 320,
      );
    });

    testWidgets('has corners of 16 and the big shadow of the design', (
      tester,
    ) async {
      await _openWelcome(tester);

      final card = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(WelcomeHero),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final decoration = card.decoration as BoxDecoration;
      expect(decoration.borderRadius, BorderRadius.circular(16));
      expect(decoration.boxShadow, AppShadows.heroCard);
      // No fill under the picture: it would make a light line at the soft edge of
      // the round corners.
      expect(decoration.color, isNull);
      final clip = tester.widget<ClipRRect>(
        find
            .descendant(
              of: find.byType(WelcomeHero),
              matching: find.byType(ClipRRect),
            )
            .first,
      );
      expect(clip.borderRadius, BorderRadius.circular(16));
    });

    testWidgets('shows the picture, cut in the middle, and a veil on it', (
      tester,
    ) async {
      await _openWelcome(tester);

      final picture = tester.widget<Image>(
        _photo('assets/images/welcome_hero.jpg'),
      );
      expect(picture.fit, BoxFit.cover);

      // The veil: the color of the page, 100% at the bottom, 75% in the middle
      // and 30% at the top.
      final veil = tester
          .widgetList<DecoratedBox>(
            find.descendant(
              of: find.byType(WelcomeHero),
              matching: find.byType(DecoratedBox),
            ),
          )
          .map((box) => (box.decoration as BoxDecoration).gradient)
          .whereType<LinearGradient>()
          .single;
      expect(veil.begin, Alignment.bottomCenter);
      expect(veil.end, Alignment.topCenter);
      expect(veil.stops, [0, 0.5, 1]);
      final page = AppColors.backgroundPage.toARGB32() & 0x00FFFFFF;
      expect(veil.colors.map((c) => c.toARGB32() & 0x00FFFFFF), [
        page,
        page,
        page,
      ]);
      expect(veil.colors[0].a, closeTo(1.0, 0.005));
      expect(veil.colors[1].a, closeTo(0.75, 0.005));
      expect(veil.colors[2].a, closeTo(0.30, 0.005));
    });

    testWidgets('the pill at the top left says where and how many', (
      tester,
    ) async {
      await _openWelcome(tester);

      final text = find.textContaining(
        'Brooklyn Sound Node',
        findRichText: true,
      );
      expect(text, findsOneWidget);
      // Figma: the pill is 28 high and 16 pixels from the corner of the card.
      final pill = tester.getRect(
        find.ancestor(of: text, matching: find.byType(ClipRRect)).first,
      );
      _expectBox('pill', pill, left: 36, top: 16, height: 28);
      // Figma: 216 wide. The text of Flutter is about 1 pixel narrower.
      expect(pill.width, closeTo(216, 3), reason: 'pill: width');
      // The text starts 12 + 8 + 8 pixels inside the pill.
      _expectBox(
        'pill text',
        tester.getRect(text),
        left: 36 + 12 + 8 + 8,
        top: 22,
        height: 16,
        within: 0.5,
      );

      // The 2 colors of the text: the place, and "12 active" in green.
      final rich = tester.widget<RichText>(
        find
            .descendant(
              of: find.byType(WelcomeHero),
              matching: find.byType(RichText),
            )
            .first,
      );
      // `Text.rich` puts our span inside a span of its own: the text of the
      // place has the color of our span (the main text color), and only the
      // words "12 active" have a color of their own.
      final whole = (rich.text as TextSpan).children!.single as TextSpan;
      expect(whole.style!.color, AppColors.textPrimary);
      final parts = whole.children!.cast<TextSpan>();
      expect(parts.map((part) => part.text), [
        'Brooklyn Sound Node · ',
        '12 active',
      ]);
      expect(parts.first.style, isNull);
      expect(parts.last.style!.color, AppColors.statusSuccess);
    });

    testWidgets('the pill at the top right holds 3 faces', (tester) async {
      await _openWelcome(tester);

      final faces = find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName.contains('listener_'),
      );
      expect(faces, findsNWidgets(3));
      // Figma: the first face is at the back, the third one is on top.
      expect(
        tester
            .widgetList<Image>(faces)
            .map((face) => (face.image as AssetImage).assetName),
        [
          'assets/images/listener_1.jpg',
          'assets/images/listener_2.jpg',
          'assets/images/listener_3.jpg',
        ],
      );
      // Figma: 3 faces of 24, each 16 pixels after the one before (they overlap
      // by 8), 4 pixels inside a pill of 64 x 32 that is 16 pixels from the
      // corner of the card.
      for (var i = 0; i < 3; i++) {
        _expectBox(
          'face ${i + 1}',
          tester.getRect(faces.at(i)),
          left: 290 + 4 + i * 16.0,
          top: 20,
          width: 24,
          height: 24,
        );
      }
      final pill = tester.getRect(
        find.ancestor(of: faces.first, matching: find.byType(ClipRRect)).first,
      );
      _expectBox('pill', pill, left: 290, top: 16, width: 64, height: 32);
    });

    testWidgets(
      'the 2 pills are frosted glass: a blur of 12 and a dark color',
      (tester) async {
        await _openWelcome(tester);

        final glass = find.descendant(
          of: find.byType(WelcomeHero),
          matching: find.byType(BackdropFilter),
        );
        expect(glass, findsNWidgets(2));
        final pills = tester.widgetList<BackdropFilter>(glass).toList();
        for (final pill in pills) {
          // Figma: a background blur of 12 is a sigma of 6 (see `AppShadows`).
          expect(pill.filter, ImageFilter.blur(sigmaX: 6, sigmaY: 6));
        }
        // The card color on the glass, at 90% for the place and 80% for the faces.
        final colors = pills.map((pill) => (pill.child! as ColoredBox).color);
        final card = AppColors.surfaceCard.toARGB32() & 0x00FFFFFF;
        expect(colors.map((c) => c.toARGB32() & 0x00FFFFFF), [card, card]);
        expect(colors.first.a, closeTo(0.9, 0.005));
        expect(colors.last.a, closeTo(0.8, 0.005));
      },
    );

    testWidgets('the logo: a tile of 40, a green dot with a ring, the name', (
      tester,
    ) async {
      await _openWelcome(tester);

      // Figma: the lockup starts at (36, 248). The tile is 3 pixels lower, and
      // the sign of 24 is 8 pixels inside the tile.
      _expectBox(
        'sign',
        tester.getRect(_icon('assets/icons/radio_logo.svg')),
        left: 36 + 8,
        top: 251 + 8,
        width: 24,
        height: 24,
      );

      _expectBox(
        'name',
        tester.getRect(find.text('Music Room')),
        left: 88,
        top: 248,
        height: 24,
      );
      _expectBox(
        'hub',
        tester.getRect(find.text('Session Hub v2.4')),
        left: 88,
        top: 275.5,
        height: 16,
      );

      // The dot: 10 pixels, on the bottom right corner of the tile.
      final dot = find.descendant(
        of: find.byType(WelcomeHero),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is SizedBox && widget.width == 10 && widget.height == 10,
        ),
      );
      _expectBox(
        'dot',
        tester.getRect(dot),
        left: 68,
        top: 283,
        width: 10,
        height: 10,
      );
    });

    testWidgets('the name is Plus Jakarta Sans Bold 18', (tester) async {
      await _openWelcome(tester);

      final style = tester.widget<Text>(find.text('Music Room')).style!;
      expect(style.fontFamily, AppText.titleFont);
      expect(style.fontWeight, FontWeight.w700);
      expect(style.fontSize, 18);
      expect(style.letterSpacing, -0.45);
    });
  });

  group('the headline (Figma 1:2489)', () {
    testWidgets('is 24 pixels under the card, and 4 pixels inside the page', (
      tester,
    ) async {
      await _openWelcome(tester);

      // 2 lines of 35.
      _expectBox(
        'heading',
        tester.getRect(_heading),
        left: 24,
        top: 344,
        height: 70,
      );
      // 6.875 under it, 2 lines of 22.75 (the box is 46 high, like in Figma).
      _expectBox(
        'copy',
        tester.getRect(_copy),
        left: 24,
        top: 420.875,
        height: 46,
      );
    });

    testWidgets('the first line is Bold, and "together." is italic and cyan', (
      tester,
    ) async {
      await _openWelcome(tester);

      final rich = tester.widget<RichText>(
        find.byWidgetPredicate(
          (widget) =>
              widget is RichText &&
              widget.text.toPlainText() == 'Music sounds better\ntogether.',
        ),
      );
      final whole = (rich.text as TextSpan).children!.single as TextSpan;
      expect(whole.style!.fontFamily, AppText.titleFont);
      expect(whole.style!.fontWeight, FontWeight.w700);
      expect(whole.style!.fontSize, 28);
      expect(whole.style!.letterSpacing, -0.7);
      expect(whole.style!.color, AppColors.textPrimary);
      final parts = whole.children!.cast<TextSpan>();
      expect(parts.map((part) => part.text), [
        'Music sounds better\n',
        'together.',
      ]);
      expect(parts.last.style!.fontStyle, FontStyle.italic);
      expect(parts.last.style!.color, AppColors.actionPrimary);
    });

    testWidgets('the text is soft, Inter Regular 14, with a line of 22.75', (
      tester,
    ) async {
      await _openWelcome(tester);

      final style = tester.widget<Text>(_copy).style!;
      expect(style.fontFamily, AppText.bodyFont);
      expect(style.fontSize, 14);
      expect(style.color, AppColors.textSoft);
      expect(style.height! * style.fontSize!, closeTo(22.75, 0.001));
    });
  });

  group('the teaser card (Figma 1:2535)', () {
    testWidgets('is 350 x 82, 28 pixels above the buttons', (tester) async {
      await _openWelcome(tester);

      _expectBox(
        'card',
        tester.getRect(find.byType(WelcomeTeaserCard)),
        left: 20,
        top: 491.5,
        width: 350,
        height: 82,
      );
    });

    testWidgets('has a picture of 44, and 3 lines of 16, 20 and 18', (
      tester,
    ) async {
      await _openWelcome(tester);

      _expectBox(
        'picture',
        tester.getRect(_photo('assets/images/teaser_thumbnail.jpg')),
        left: 34,
        // Figma: the picture is in the middle of the 54 pixels of the card (5
        // pixels under the top of the texts).
        top: 510.5,
        width: 44,
        height: 44,
      );
      _expectBox(
        'label',
        tester.getRect(find.text('NOW STREAMING NEARBY')),
        top: 505.5,
        height: 16,
      );
      _expectBox(
        'room',
        tester.getRect(find.text('Late Night Loft Radio')),
        left: 90,
        top: 521.5,
        height: 20,
      );
      _expectBox(
        'what plays',
        tester.getRect(find.text('Playing • Floating Points')),
        left: 90,
        top: 541.5,
        height: 18,
      );
    });

    testWidgets('the picture has a cyan veil of 20%, in the overlay mode', (
      tester,
    ) async {
      await _openWelcome(tester);

      // Figma: the layer "Overlay" is the main cyan at 20%, blended with the
      // overlay mode (the picture stays dark and warm).
      final veil = tester.widget<ColorFiltered>(
        find.descendant(
          of: find.byType(WelcomeTeaserCard),
          matching: find.byType(ColorFiltered),
        ),
      );
      expect(
        veil.colorFilter,
        ColorFilter.mode(
          AppColors.actionPrimary.withValues(alpha: 0.2),
          BlendMode.overlay,
        ),
      );
      // The picture is inside the veil.
      expect(
        find.descendant(
          of: find.byType(ColorFiltered),
          matching: _photo('assets/images/teaser_thumbnail.jpg'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('the label is green, the guests are cyan, with an arrow', (
      tester,
    ) async {
      await _openWelcome(tester);

      expect(
        tester.widget<Text>(find.text('NOW STREAMING NEARBY')).style!.color,
        AppColors.statusSuccess,
      );
      expect(
        tester.widget<Text>(find.text('8 guests')).style!.color,
        AppColors.actionPrimary,
      );
      // The arrow ends 14 pixels from the right edge of the card.
      final arrow = tester.getRect(_icon('assets/icons/arrow_right.svg'));
      expect(arrow.right, closeTo(20 + 350 - 14, 0.01));
    });

    testWidgets('does nothing when it is tapped: it is a picture', (
      tester,
    ) async {
      final router = await _openWelcome(tester);

      await tester.tap(find.byType(WelcomeTeaserCard));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, AppRoutes.welcome);
      expect(tester.takeException(), isNull);
    });
  });

  group('the buttons (Figma 1:2556)', () {
    testWidgets('Create account is 350 x 52, then Log in with Email 350 x 50', (
      tester,
    ) async {
      await _openWelcome(tester);

      _expectBox(
        'create',
        tester.getRect(find.byType(PrimaryButton)),
        left: 20,
        top: 601.5,
        width: 350,
        height: 52,
      );
      _expectBox(
        'log in',
        tester.getRect(find.byType(SecondaryButton)),
        left: 20,
        top: 665.5,
        width: 350,
        height: 50,
      );
    });

    testWidgets('each has its icon, 8 pixels from the text', (tester) async {
      await _openWelcome(tester);

      final note = tester.getRect(_icon('assets/icons/music_note.svg'));
      final create = tester.getRect(find.text('Create account'));
      expect(note.size, const Size(10, 15));
      expect(create.left - note.right, closeTo(8, 0.01));
      // The icon and the text are in the middle of the button, together.
      expect((note.left + create.right) / 2, closeTo(195, 0.5));

      final envelope = tester.getRect(_icon('assets/icons/envelope.svg'));
      final logIn = tester.getRect(find.text('Log in with Email'));
      expect(envelope.size.width, closeTo(16.67, 0.01));
      expect(envelope.size.height, closeTo(13.33, 0.01));
      expect(logIn.left - envelope.right, closeTo(8, 0.01));
      expect((envelope.left + logIn.right) / 2, closeTo(195, 0.5));
    });

    testWidgets('the 2 labels have the letter spacing of this frame', (
      tester,
    ) async {
      await _openWelcome(tester);

      expect(
        tester.widget<Text>(find.text('Create account')).style!.letterSpacing,
        0.35,
      );
      expect(
        tester
            .widget<Text>(find.text('Log in with Email'))
            .style!
            .letterSpacing,
        0.14,
      );
    });

    testWidgets('the second button is the card one, with a softer envelope', (
      tester,
    ) async {
      await _openWelcome(tester);

      final logIn = tester.widget<SecondaryButton>(
        find.byType(SecondaryButton),
      );
      expect(logIn.kind, SecondaryButtonKind.card);
      expect(logIn.iconColor, AppColors.textSoft);
    });

    testWidgets(
      'Create account opens Register, Log in with Email opens Log in',
      (tester) async {
        final router = await _openWelcome(tester);

        await tester.tap(find.text('Create account'));
        await tester.pumpAndSettle();
        expect(find.byType(RegisterPage), findsOneWidget);
        expect(
          router.routeInformationProvider.value.uri.path,
          AppRoutes.register,
        );

        router.go(AppRoutes.welcome);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Log in with Email'));
        await tester.pumpAndSettle();
        expect(find.byType(LoginPage), findsOneWidget);
        expect(router.routeInformationProvider.value.uri.path, AppRoutes.login);
      },
    );
  });

  group('Google and Facebook (Figma 1:2571)', () {
    testWidgets('the line is quiet, with its text in the middle of a row', (
      tester,
    ) async {
      await _openWelcome(tester);

      final label = find.text('OR CONNECT WITH');
      // Figma: the text is in the middle of a box of 32, 8 under its top.
      expect(tester.getRect(label).center.dy, closeTo(743.5, 0.5));
      final style = tester.widget<Text>(label).style!;
      expect(style.color, AppColors.textMuted);
      expect(style.letterSpacing, 0.6);
      // Figma: 16 pixels between the text and each line (14 on the forms).
      final text = tester.getRect(label);
      final lines = find.byWidgetPredicate(
        (widget) =>
            widget is ColoredBox && widget.color == AppColors.surfaceRaised,
      );
      expect(text.left - tester.getRect(lines.at(0)).right, closeTo(16, 0.01));
      expect(tester.getRect(lines.at(1)).left - text.right, closeTo(16, 0.01));
    });

    testWidgets('the 2 buttons are 169 x 48 and darker than on the forms', (
      tester,
    ) async {
      await _openWelcome(tester);

      final buttons = find.byType(SocialButton);
      expect(buttons, findsNWidgets(2));
      // Figma: 12 pixels between them. (The row is 0.5 pixel higher than in
      // Figma: the box of the line has an odd height there.)
      _expectBox(
        'google',
        tester.getRect(buttons.at(0)),
        left: 20,
        top: 771,
        width: 169,
        height: 48,
      );
      _expectBox(
        'facebook',
        tester.getRect(buttons.at(1)),
        left: 201,
        top: 771,
        width: 169,
        height: 48,
      );
      for (final button in tester.widgetList<SocialButton>(buttons)) {
        expect(button.background, AppColors.surfaceChip);
      }
    });

    testWidgets('they are active (what they do is in the tests of 1.18)', (
      tester,
    ) async {
      await _openWelcome(tester);

      for (final button in tester.widgetList<SocialButton>(
        find.byType(SocialButton),
      )) {
        expect(button.onPressed, isNotNull, reason: button.provider.title);
        expect(button.isLoading, isFalse);
      }
    });
  });

  group('the fine print (Figma 1:2594)', () {
    testWidgets('2 lines of 15 in the middle, then the lock line of 16', (
      tester,
    ) async {
      await _openWelcome(tester);

      final terms = tester.getRect(_terms);
      expect(terms.top, closeTo(851.5, 0.01));
      expect(terms.height, closeTo(30, 0.01));
      expect(terms.center.dx, closeTo(195, 0.5));

      final lock = tester.getRect(
        find.text('Decentralized audio session encryption'),
      );
      _expectBox('lock line', lock, top: 889.5, height: 16);
      expect(lock.bottom, closeTo(905.5, 0.01));
    });

    testWidgets(
      '"Terms" and "Privacy Architecture" are underlined and lighter',
      (tester) async {
        await _openWelcome(tester);

        final rich = tester.widget<RichText>(
          find.byWidgetPredicate(
            (widget) =>
                widget is RichText &&
                widget.text.toPlainText().startsWith('By continuing'),
          ),
        );
        final root = (rich.text as TextSpan).children!.single as TextSpan;
        final parts = {
          for (final span in root.children!.cast<TextSpan>())
            span.text!: span.style,
        };
        expect(root.style!.color, AppColors.textMuted);
        expect(parts.keys, [
          'By continuing, you agree to our ',
          'Terms',
          ' and ',
          'Privacy Architecture',
          '.',
        ]);
        for (final word in ['Terms', 'Privacy Architecture']) {
          expect(
            parts[word]!.decoration,
            TextDecoration.underline,
            reason: word,
          );
          expect(parts[word]!.color, AppColors.textPrimary, reason: word);
        }
        expect(parts['.'], isNull);
      },
    );

    testWidgets('the lock is 8 x 10.5, 6 pixels from the text', (tester) async {
      await _openWelcome(tester);

      final lock = tester.getRect(_icon('assets/icons/lock.svg'));
      final text = tester.getRect(
        find.text('Decentralized audio session encryption'),
      );
      expect(lock.size, const Size(8, 10.5));
      expect(text.left - lock.right, closeTo(6, 0.01));
    });
  });

  group('the whole page', () {
    testWidgets('scrolls on a short screen, without an overflow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await pumpApp(tester, location: AppRoutes.welcome);

      expect(tester.takeException(), isNull);
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -2000),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      // The end of the page is on the screen after the scroll.
      expect(
        find.text('Decentralized audio session encryption'),
        findsOneWidget,
      );
    });

    testWidgets('big text on a narrow screen does not overflow either', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpApp(tester, location: AppRoutes.welcome);

      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -3000),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('the 5 pictures and the 6 icons of the design are in the app', (
      tester,
    ) async {
      for (final file in [
        'assets/images/welcome_hero.jpg',
        'assets/images/listener_1.jpg',
        'assets/images/listener_2.jpg',
        'assets/images/listener_3.jpg',
        'assets/images/teaser_thumbnail.jpg',
        'assets/icons/radio_logo.svg',
        'assets/icons/waveform.svg',
        'assets/icons/envelope.svg',
        'assets/icons/lock.svg',
        'assets/icons/arrow_right.svg',
        'assets/icons/music_note.svg',
      ]) {
        expect(File(file).existsSync(), isTrue, reason: file);
        expect(File(file).lengthSync(), greaterThan(300), reason: file);
      }
    });
  });
}
