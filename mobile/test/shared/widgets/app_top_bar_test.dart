import 'dart:convert';

import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/app_avatar.dart';
import 'package:app/shared/widgets/app_top_bar.dart';
import 'package:app/shared/widgets/premium_ring.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The numbers come from the Figma component "Top bar" (`17:51830`): 390 x 64.

/// Puts the bar at the top of a page that is [width] pixels wide.
Widget _page(Widget bar, {double width = 390}) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: width, child: bar),
      ),
    ),
  );
}

AppTopBar _bar({
  String title = 'Create account',
  VoidCallback? onBack,
  Widget? trailing,
}) {
  return AppTopBar(title: title, onBack: onBack, trailing: trailing);
}

/// The square box of the back button: dark grey, round corners of 12.
Finder _backBox() {
  return find.byWidgetPredicate(
    (widget) =>
        widget is DecoratedBox &&
        widget.decoration is BoxDecoration &&
        (widget.decoration as BoxDecoration).borderRadius ==
            BorderRadius.circular(12) &&
        (widget.decoration as BoxDecoration).color != null,
  );
}

/// The round box of the profile button: a cyan circle.
Finder _profileCircle() {
  return find.byWidgetPredicate(
    (widget) =>
        widget is Container &&
        widget.decoration is BoxDecoration &&
        (widget.decoration as BoxDecoration).shape == BoxShape.circle,
  );
}

Color? _colorOf(WidgetTester tester, Finder box) {
  final widget = tester.widget(box);
  final decoration = widget is DecoratedBox
      ? widget.decoration
      : (widget as Container).decoration;
  return (decoration as BoxDecoration).color;
}

void main() {
  // The real fonts, so a title has its real width (the test font is wider).
  setUpAll(loadAppFonts);

  group('the layout', () {
    testWidgets('is 64 high and as wide as the space it has', (tester) async {
      await tester.pumpWidget(_page(_bar(onBack: () {})));

      expect(tester.getSize(find.byType(AppTopBar)), const Size(390, 64));
    });

    testWidgets('the back button is 44 x 44, 20 from the left edge, in the '
        'middle of the bar', (tester) async {
      await tester.pumpWidget(_page(_bar(onBack: () {})));

      final rect = tester.getRect(_backBox());
      expect(rect.size, const Size(44, 44));
      expect(rect.left, 20);
      expect(rect.top, 10);
    });

    testWidgets('the title has all the space between the two places (242 '
        'pixels)', (tester) async {
      await tester.pumpWidget(
        _page(
          _bar(
            onBack: () {},
            trailing: TopBarProfileButton(onPressed: () {}),
          ),
        ),
      );

      // 20 + 44 + 10 = 74 on the left, 390 - 74 = 316 on the right.
      final title = tester.getRect(find.text('Create account'));
      expect(title.left, greaterThanOrEqualTo(74));
      expect(title.right, lessThanOrEqualTo(316));
      final box = tester.getRect(
        find.ancestor(
          of: find.text('Create account'),
          matching: find.byType(Expanded),
        ),
      );
      expect(box.left, 74);
      expect(box.width, 242);
    });

    testWidgets('the title is in the middle of the screen, with or without the '
        'buttons', (tester) async {
      await tester.pumpWidget(_page(_bar(onBack: () {})));
      expect(tester.getCenter(find.text('Create account')).dx, 195);

      await tester.pumpWidget(
        _page(
          _bar(
            onBack: () {},
            trailing: TopBarProfileButton(onPressed: () {}),
          ),
        ),
      );
      expect(tester.getCenter(find.text('Create account')).dx, 195);

      await tester.pumpWidget(_page(_bar()));
      expect(tester.getCenter(find.text('Create account')).dx, 195);
    });
  });

  group('the text', () {
    testWidgets('SALA DE MUSICA is the label style in the soft color, then the '
        'title', (tester) async {
      await tester.pumpWidget(_page(_bar(onBack: () {})));

      final brand = tester.widget<Text>(find.text('SALA DE MUSICA')).style!;
      expect(brand.color, AppColors.textSoft);
      expect(brand.fontFamily, 'Inter');
      expect(brand.fontSize, 12);
      expect(brand.fontWeight, FontWeight.w500);
      expect(brand.letterSpacing, 0.6);
      expect(brand.height! * brand.fontSize!, closeTo(16, 0.001));

      // The brand is above the title: 16 and 28 pixels, 44 in all, in the
      // middle of the 64.
      final brandRect = tester.getRect(find.text('SALA DE MUSICA'));
      final titleRect = tester.getRect(find.text('Create account'));
      expect(brandRect.height, 16);
      expect(titleRect.height, 28);
      expect(titleRect.top, brandRect.bottom);
      expect(brandRect.top, 10);
    });

    testWidgets('a titleStyle replaces the title style (the Now Playing '
        'header: 18 with a line of 24)', (tester) async {
      final style = AppText.title18.copyWith(
        height: 24 / 18,
        letterSpacing: -0.09,
      );
      await tester.pumpWidget(
        _page(AppTopBar(title: 'Now Playing', titleStyle: style)),
      );

      final text = tester.widget<Text>(find.text('Now Playing'));
      expect(text.style, style);
      expect(tester.getSize(find.text('Now Playing')).height, 24);
      // The others are not touched.
      expect(
        tester.widget<Text>(find.text('SALA DE MUSICA')).style!.fontSize,
        12,
      );
    });

    testWidgets('the title is Plus Jakarta Sans SemiBold 22, centered', (
      tester,
    ) async {
      await tester.pumpWidget(_page(_bar(onBack: () {})));

      final text = tester.widget<Text>(find.text('Create account'));
      expect(text.textAlign, TextAlign.center);
      expect(text.style!.color, AppColors.textPrimary);
      expect(text.style!.fontFamily, 'Plus Jakarta Sans');
      expect(text.style!.fontSize, 22);
      expect(text.style!.fontWeight, FontWeight.w600);
      expect(text.style!.letterSpacing, -0.5);
      expect(text.style!.height! * text.style!.fontSize!, closeTo(28, 0.001));
    });

    testWidgets('a title that is too long ends with "…", on one line', (
      tester,
    ) async {
      const long = 'A page with a very very long title that cannot fit';
      await tester.pumpWidget(
        _page(
          _bar(
            title: long,
            onBack: () {},
            trailing: TopBarProfileButton(onPressed: () {}),
          ),
        ),
      );

      final text = tester.widget<Text>(find.text(long));
      expect(text.maxLines, 1);
      expect(text.overflow, TextOverflow.ellipsis);
      // The text really did not fit, so Flutter cut it with "…".
      final paragraph = tester.renderObject<RenderParagraph>(find.text(long));
      expect(paragraph.didExceedMaxLines, isTrue);
      // Still 28 high: one line. And no "overflowed by N pixels" error.
      expect(tester.getRect(find.text(long)).height, 28);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a short title is not cut', (tester) async {
      await tester.pumpWidget(_page(_bar(onBack: () {})));

      final paragraph = tester.renderObject<RenderParagraph>(
        find.text('Create account'),
      );
      expect(paragraph.didExceedMaxLines, isFalse);
    });
  });

  group('the back button', () {
    testWidgets(
      'is dark grey with round corners of 12, and the arrow is soft',
      (tester) async {
        await tester.pumpWidget(_page(_bar(onBack: () {})));

        expect(_colorOf(tester, _backBox()), AppColors.surfaceChip);
        final arrow = tester.widget<SvgPicture>(
          find.descendant(of: _backBox(), matching: find.byType(SvgPicture)),
        );
        expect(
          arrow.colorFilter,
          const ColorFilter.mode(AppColors.textSoft, BlendMode.srcIn),
        );
        expect(
          arrow.bytesLoader.toString(),
          contains('assets/icons/chevron_left.svg'),
        );
      },
    );

    testWidgets('a tap calls onBack, and the button is called Back', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(_page(_bar(onBack: () => taps++)));

      expect(find.byTooltip('Back'), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      expect(taps, 1);
    });

    testWidgets('a sheet can give another arrow and another name (the arrow '
        'that goes down, called Close)', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _page(
          AppTopBar(
            title: 'Change password',
            onBack: () => taps++,
            backIconAsset: 'assets/icons/chevron_down.svg',
            backLabel: 'Close',
          ),
        ),
      );

      final arrow = tester.widget<SvgPicture>(
        find.descendant(of: _backBox(), matching: find.byType(SvgPicture)),
      );
      expect(
        arrow.bytesLoader.toString(),
        contains('assets/icons/chevron_down.svg'),
      );
      expect(find.byTooltip('Close'), findsOneWidget);
      expect(find.byTooltip('Back'), findsNothing);
      await tester.tap(find.byTooltip('Close'));
      expect(taps, 1);
    });

    testWidgets('a tap anywhere on the 44 x 44 square works', (tester) async {
      var taps = 0;
      await tester.pumpWidget(_page(_bar(onBack: () => taps++)));

      // The corner of the square (the arrow is in the middle).
      await tester.tapAt(const Offset(22, 12));
      expect(taps, 1);
    });

    testWidgets('without onBack there is no back button', (tester) async {
      await tester.pumpWidget(_page(_bar()));

      expect(find.byTooltip('Back'), findsNothing);
      expect(find.byType(SvgPicture), findsNothing);
    });

    testWidgets('a finger on it gives it a veil, and it goes away', (
      tester,
    ) async {
      await tester.pumpWidget(_page(_bar(onBack: () {})));
      final normal = _colorOf(tester, _backBox());

      final finger = await tester.startGesture(tester.getCenter(_backBox()));
      // The tooltip also listens to this finger (for a long press), so the
      // button hears it after 100 ms.
      await tester.pump(const Duration(milliseconds: 150));
      expect(_colorOf(tester, _backBox()), isNot(normal));

      await finger.up();
      await tester.pump(const Duration(milliseconds: 150));
      expect(_colorOf(tester, _backBox()), normal);
    });
  });

  group('the profile button', () {
    testWidgets('is a cyan circle of 32 in a place of 44, 20 from the right '
        'edge', (tester) async {
      await tester.pumpWidget(
        _page(
          _bar(
            onBack: () {},
            trailing: TopBarProfileButton(onPressed: () {}),
          ),
        ),
      );

      final circle = tester.getRect(_profileCircle());
      expect(circle.size, const Size(32, 32));
      expect(_colorOf(tester, _profileCircle()), AppColors.accentCyan);
      // The place is 44 wide and ends 20 pixels before the edge: 326 to 370.
      expect(circle.center, const Offset(348, 32));
    });

    testWidgets('the person is dark, 16 pixels', (tester) async {
      await tester.pumpWidget(
        _page(
          _bar(
            onBack: () {},
            trailing: TopBarProfileButton(onPressed: () {}),
          ),
        ),
      );

      final person = tester.widget<SvgPicture>(
        find.descendant(
          of: _profileCircle(),
          matching: find.byType(SvgPicture),
        ),
      );
      expect(
        person.colorFilter,
        const ColorFilter.mode(AppColors.textOnPrimary, BlendMode.srcIn),
      );
      expect(
        person.bytesLoader.toString(),
        contains('assets/icons/user_round.svg'),
      );
    });

    testWidgets('a tap calls onPressed, and the button is called Profile', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        _page(
          _bar(
            onBack: () {},
            trailing: TopBarProfileButton(onPressed: () => taps++),
          ),
        ),
      );

      expect(find.byTooltip('Profile'), findsOneWidget);
      await tester.tap(find.byTooltip('Profile'));
      expect(taps, 1);
    });

    testWidgets('a tap next to the circle (inside the 44 x 44 place) works', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        _page(
          _bar(
            onBack: () {},
            trailing: TopBarProfileButton(onPressed: () => taps++),
          ),
        ),
      );

      // 3 pixels from the circle, still inside the place of 44.
      await tester.tapAt(const Offset(348 + 19, 32));
      expect(taps, 1);
    });

    testWidgets('a finger on it gives the circle a veil', (tester) async {
      await tester.pumpWidget(
        _page(
          _bar(
            onBack: () {},
            trailing: TopBarProfileButton(onPressed: () {}),
          ),
        ),
      );
      final normal = _colorOf(tester, _profileCircle());

      final finger = await tester.startGesture(
        tester.getCenter(_profileCircle()),
      );
      // The tooltip also listens to this finger, so the button hears it after
      // 100 ms.
      await tester.pump(const Duration(milliseconds: 150));
      expect(_colorOf(tester, _profileCircle()), isNot(normal));
      await finger.up();
    });
  });

  group('the profile button with the picture of the user (2026-11-18)', () {
    final pixel = MemoryImage(
      base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
        '60e6kgAAAABJRU5ErkJggg==',
      ),
    );

    Widget withPicture({bool premium = false, VoidCallback? onPressed}) =>
        _page(
          _bar(
            onBack: () {},
            trailing: TopBarProfileButton(
              onPressed: onPressed ?? () {},
              image: pixel,
              premium: premium,
            ),
          ),
        );

    /// The veil over the picture: a round box, clear at rest.
    Finder veil() => find.descendant(
      of: find.byType(TopBarProfileButton),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).shape == BoxShape.circle &&
            (widget.decoration as BoxDecoration).color != null,
      ),
    );

    testWidgets('the picture takes the place of the cyan circle: 32 wide, '
        'at the same place', (tester) async {
      await tester.pumpWidget(withPicture());

      expect(find.byType(AppAvatar), findsOneWidget);
      expect(tester.getSize(find.byType(AppAvatar)), const Size(32, 32));
      // The place of the circle: the right place of 44 starts 20 from the edge (326 to 370), the
      // circle is in its middle.
      expect(tester.getCenter(find.byType(AppAvatar)), const Offset(348, 32));
      expect(tester.getSize(find.byTooltip('Profile')), const Size(44, 44));
      // No cyan circle behind it.
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).color ==
                  AppColors.accentCyan,
        ),
        findsNothing,
      );
    });

    testWidgets('without a picture it is still the cyan circle', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(
          _bar(
            onBack: () {},
            trailing: TopBarProfileButton(onPressed: () {}),
          ),
        ),
      );

      expect(find.byType(AppAvatar), findsNothing);
      expect(_profileCircle(), findsOneWidget);
    });

    testWidgets('a tap on the picture calls onPressed, and the button is '
        'called Profile', (tester) async {
      var taps = 0;
      await tester.pumpWidget(withPicture(onPressed: () => taps++));

      expect(find.byTooltip('Profile'), findsOneWidget);
      await tester.tap(find.byType(AppAvatar));
      expect(taps, 1);
    });

    testWidgets('a Premium account has the ring of the primary color inside '
        'the same 32', (tester) async {
      await tester.pumpWidget(withPicture(premium: true));

      expect(tester.widget<AppAvatar>(find.byType(AppAvatar)).premium, isTrue);
      expect(find.byType(PremiumRing), findsOneWidget);
      expect(tester.getSize(find.byType(AppAvatar)), const Size(32, 32));
    });

    testWidgets('a Free account has no ring', (tester) async {
      await tester.pumpWidget(withPicture());

      expect(find.byType(PremiumRing), findsNothing);
    });

    testWidgets('a finger on the picture puts the same veil over it, and it '
        'goes away', (tester) async {
      await tester.pumpWidget(withPicture());
      Color veilColor() =>
          (tester.widget<DecoratedBox>(veil()).decoration as BoxDecoration)
              .color!;
      expect(veilColor().a, 0);

      final finger = await tester.startGesture(
        tester.getCenter(find.byType(AppAvatar)),
      );
      await tester.pump(const Duration(milliseconds: 150));
      expect(veilColor().a, greaterThan(0));
      await finger.up();
      await tester.pump(const Duration(milliseconds: 150));
      expect(veilColor().a, 0);
    });
  });

  group('the text action (Save)', () {
    testWidgets('a word in cyan, Inter Semi Bold 14, in a place of 44 x 44 at '
        'the right edge (20 from it)', (tester) async {
      await tester.pumpWidget(
        _page(
          _bar(
            onBack: () {},
            trailing: TopBarTextAction(label: 'Save', onPressed: () {}),
          ),
        ),
      );

      expect(
        tester.getRect(find.byType(TopBarTextAction)),
        const Rect.fromLTWH(326, 10, 44, 44),
      );
      final text = tester.widget<Text>(find.text('Save'));
      expect(text.maxLines, 1);
      final style = DefaultTextStyle.of(tester.element(find.text('Save')))
          .style;
      expect(style.fontSize, 14);
      expect(style.fontWeight, FontWeight.w600);
      expect(style.color, AppColors.accentCyan);
      // The word is in the middle of its place (Figma: 5.5 from the left).
      final word = tester.getRect(find.text('Save'));
      expect(word.center.dx, closeTo(326 + 22, 0.6));
      expect(word.center.dy, closeTo(10 + 22, 0.6));
    });

    testWidgets('the whole word shows, 5.5 from the left of its place (the '
        'button has no padding of its own)', (tester) async {
      await tester.pumpWidget(
        _page(
          _bar(
            onBack: () {},
            trailing: TopBarTextAction(label: 'Save', onPressed: () {}),
          ),
        ),
      );

      final word = tester.getRect(find.text('Save'));
      expect(word.left - 326, closeTo(5.5, 1));
      expect(word.width, closeTo(33, 1.5));
    });

    testWidgets('the line of the word is 17 high (Figma: an "Auto" line for a '
        'text of 14)', (tester) async {
      await tester.pumpWidget(
        _page(
          _bar(
            onBack: () {},
            trailing: TopBarTextAction(label: 'Save', onPressed: () {}),
          ),
        ),
      );

      expect(tester.getRect(find.text('Save')).height, closeTo(17, 0.01));
    });

    testWidgets('the shape of the button (the press and the focus) has round '
        'corners of 12, like the back button', (tester) async {
      await tester.pumpWidget(
        _page(
          _bar(
            onBack: () {},
            trailing: TopBarTextAction(label: 'Save', onPressed: () {}),
          ),
        ),
      );

      final shape = tester
          .widget<TextButton>(find.byType(TextButton))
          .style!
          .shape!
          .resolve(<WidgetState>{});
      expect(
        shape,
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      );
    });

    testWidgets('a tap calls onPressed', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _page(
          _bar(
            onBack: () {},
            trailing: TopBarTextAction(label: 'Save', onPressed: () => taps++),
          ),
        ),
      );

      await tester.tap(find.text('Save'));
      expect(taps, 1);
      // Anywhere in the 44 x 44 place.
      await tester.tapAt(const Offset(328, 12));
      expect(taps, 2);
    });

    testWidgets('without onPressed it is pale and does nothing', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(
          _bar(
            onBack: () {},
            trailing: const TopBarTextAction(label: 'Save', onPressed: null),
          ),
        ),
      );

      final style = DefaultTextStyle.of(tester.element(find.text('Save')))
          .style;
      expect(style.color!.a, closeTo(0.4, 0.01));
      expect(
        tester.widget<TextButton>(find.byType(TextButton)).onPressed,
        isNull,
      );
    });

    testWidgets('the title stays in the middle of the screen', (tester) async {
      await tester.pumpWidget(
        _page(
          _bar(
            title: 'Edit profile',
            onBack: () {},
            trailing: TopBarTextAction(label: 'Save', onPressed: () {}),
          ),
        ),
      );

      expect(tester.getRect(find.text('Edit profile')).center.dx, 195);
    });
  });
}
