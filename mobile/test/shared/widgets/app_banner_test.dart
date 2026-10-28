import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The numbers come from the Figma component "Banner" (`17:52580`): 350 wide,
// 12 pixels of space inside, round corners of 12, an icon of 18, 10 pixels
// between the icon and the text.

/// Puts the banner in a page, in a box 350 pixels wide.
Widget _page(Widget banner) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: 350, child: banner),
      ),
    ),
  );
}

/// The colored box of the banner.
Finder _box() {
  return find.descendant(
    of: find.byType(AppBanner),
    matching: find.byWidgetPredicate(
      (widget) =>
          widget is DecoratedBox &&
          widget.decoration is BoxDecoration &&
          (widget.decoration as BoxDecoration).color != null,
    ),
  );
}

BoxDecoration _decoration(WidgetTester tester) {
  return tester.widget<DecoratedBox>(_box()).decoration as BoxDecoration;
}

SvgPicture _icon(WidgetTester tester) {
  return tester.widget<SvgPicture>(find.byType(SvgPicture));
}

void main() {
  // The real fonts, so a message has its real width.
  setUpAll(loadAppFonts);

  /// What each kind looks like.
  final looks =
      <
        AppBannerKind,
        ({Color background, String icon, Color iconColor, Color text})
      >{
        AppBannerKind.error: (
          background: AppColors.surfaceError,
          icon: 'assets/icons/circle_alert.svg',
          iconColor: AppColors.textError,
          text: AppColors.textError,
        ),
        AppBannerKind.warning: (
          background: AppColors.surfaceWarningTint,
          icon: 'assets/icons/triangle_alert.svg',
          iconColor: AppColors.statusWarning,
          text: AppColors.textPrimary,
        ),
        AppBannerKind.success: (
          background: AppColors.surfaceSuccessTint,
          icon: 'assets/icons/circle_check.svg',
          iconColor: AppColors.statusSuccess,
          text: AppColors.statusSuccess,
        ),
        AppBannerKind.info: (
          background: AppColors.surfaceChip,
          icon: 'assets/icons/circle_alert.svg',
          iconColor: AppColors.actionPrimary,
          text: AppColors.textPrimary,
        ),
      };

  for (final entry in looks.entries) {
    final kind = entry.key;
    final look = entry.value;

    group('the ${kind.name} banner', () {
      testWidgets('has its color, round corners of 12 and 12 pixels inside', (
        tester,
      ) async {
        await tester.pumpWidget(
          _page(AppBanner(kind: kind, message: 'A short message.')),
        );

        final decoration = _decoration(tester);
        expect(decoration.color, look.background);
        expect(decoration.borderRadius, BorderRadius.circular(12));

        // 12 pixels from the edge to the icon, and to the top of the text.
        final box = tester.getRect(_box());
        expect(
          tester.getTopLeft(find.byType(SvgPicture)) - box.topLeft,
          const Offset(12, 12),
        );
        expect(
          tester.getTopLeft(find.text('A short message.')).dy - box.top,
          12,
        );
      });

      testWidgets('has its icon (18 pixels) and the text 10 pixels after it', (
        tester,
      ) async {
        await tester.pumpWidget(
          _page(AppBanner(kind: kind, message: 'A short message.')),
        );
        // Let the icon file load, so it has its size.
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump();

        final icon = _icon(tester);
        expect(icon.bytesLoader.toString(), contains(look.icon));
        expect(
          icon.colorFilter,
          ColorFilter.mode(look.iconColor, BlendMode.srcIn),
        );
        final iconRect = tester.getRect(find.byType(SvgPicture));
        expect(iconRect.size, const Size(18, 18));
        expect(
          tester.getTopLeft(find.text('A short message.')).dx - iconRect.right,
          10,
        );
      });

      testWidgets('has the message in Inter Regular 12, a line of 18', (
        tester,
      ) async {
        await tester.pumpWidget(
          _page(AppBanner(kind: kind, message: 'A short message.')),
        );

        final style = tester.widget<Text>(find.text('A short message.')).style!;
        expect(style.color, look.text);
        expect(style.fontFamily, 'Inter');
        expect(style.fontSize, 12);
        expect(style.fontWeight, FontWeight.w400);
        expect(style.height! * style.fontSize!, closeTo(18, 0.001));
      });

      testWidgets('is as wide as the space it has and 42 high for one line', (
        tester,
      ) async {
        await tester.pumpWidget(
          _page(AppBanner(kind: kind, message: 'A short message.')),
        );

        // 12 + a line of 18 + 12.
        expect(tester.getSize(find.byType(AppBanner)), const Size(350, 42));
      });
    });
  }

  group('a banner with a link', () {
    testWidgets('the link is under the message, 6 pixels away: 66 high', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(
          AppBanner(
            kind: AppBannerKind.warning,
            message: 'Your email is not verified yet. Check your inbox.',
            linkLabel: 'Verify now',
            onLinkPressed: () {},
          ),
        ),
      );

      // 12 + 18 + 6 + 18 + 12.
      expect(tester.getSize(find.byType(AppBanner)), const Size(350, 66));
      final message = tester.getRect(
        find.text('Your email is not verified yet. Check your inbox.'),
      );
      final link = tester.getRect(find.text('Verify now'));
      expect(link.top - message.bottom, 6);
      // The link starts where the message starts.
      expect(link.left, message.left);
    });

    testWidgets('the link is Inter Medium 12 in the cyan color', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(
          AppBanner(
            kind: AppBannerKind.warning,
            message: 'Not verified.',
            linkLabel: 'Verify now',
            onLinkPressed: () {},
          ),
        ),
      );

      final button = tester.widget<TextButton>(find.byType(TextButton));
      final style = button.style!;
      expect(style.foregroundColor!.resolve({}), AppColors.accentCyan);
      final textStyle = style.textStyle!.resolve({})!;
      expect(textStyle.fontFamily, 'Inter');
      expect(textStyle.fontSize, 12);
      expect(textStyle.fontWeight, FontWeight.w500);
      expect(textStyle.height! * textStyle.fontSize!, closeTo(18, 0.001));
    });

    testWidgets('a tap on the link calls onLinkPressed', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _page(
          AppBanner(
            kind: AppBannerKind.warning,
            message: 'Not verified.',
            linkLabel: 'Verify now',
            onLinkPressed: () => taps++,
          ),
        ),
      );

      await tester.tap(find.text('Verify now'));

      expect(taps, 1);
    });

    testWidgets('no link when there is no label, or no action', (tester) async {
      await tester.pumpWidget(
        _page(
          const AppBanner(
            kind: AppBannerKind.info,
            message: 'Hello.',
            linkLabel: 'Open',
          ),
        ),
      );
      expect(find.byType(TextButton), findsNothing);
      expect(find.text('Open'), findsNothing);

      await tester.pumpWidget(
        _page(
          AppBanner(
            kind: AppBannerKind.info,
            message: 'Hello.',
            onLinkPressed: () {},
          ),
        ),
      );
      expect(find.byType(TextButton), findsNothing);
    });
  });

  group('the message', () {
    testWidgets('a long message goes on more lines, and is not cut', (
      tester,
    ) async {
      const long =
          'We could not reach the server. Check your connection and the server '
          'address, then try again in a moment.';
      await tester.pumpWidget(
        _page(const AppBanner(kind: AppBannerKind.error, message: long)),
      );

      final size = tester.getSize(find.byType(AppBanner));
      // More than one line: 24 + n * 18.
      expect(size.height, greaterThan(42));
      expect((size.height - 24) % 18, 0);
      expect(find.text(long), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a screen reader says the message when the banner appears', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _page(
          const AppBanner(
            kind: AppBannerKind.error,
            message: 'Wrong email or password.',
          ),
        ),
      );

      // Flutter says a live region by its own label: the message must be the
      // label of the banner itself, not of a node under it.
      expect(
        tester.getSemantics(find.byType(AppBanner)),
        isSemantics(isLiveRegion: true, label: 'Wrong email or password.'),
      );
      expect(find.bySemanticsLabel('Wrong email or password.'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('a screen reader finds nothing else in it: the message once, '
        'no picture', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _page(
          const AppBanner(
            kind: AppBannerKind.error,
            message: 'Too many tries. Wait a minute.',
          ),
        ),
      );

      final under = <SemanticsNode>[];
      tester.getSemantics(find.byType(AppBanner)).visitChildren((node) {
        under.add(node);
        return true;
      });
      expect(under, isEmpty);
      handle.dispose();
    });

    testWidgets('with a link: the banner says the message, the link is a '
        'button of its own', (tester) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await tester.pumpWidget(
        _page(
          AppBanner(
            kind: AppBannerKind.error,
            message: 'Could not load the rooms.',
            linkLabel: 'Try again',
            onLinkPressed: () => taps++,
          ),
        ),
      );

      final banner = tester.getSemantics(find.byType(AppBanner));
      expect(
        banner,
        isSemantics(isLiveRegion: true, label: 'Could not load the rooms.'),
      );
      final under = <SemanticsNode>[];
      banner.visitChildren((node) {
        under.add(node);
        return true;
      });
      expect(under, hasLength(1));
      expect(
        under.single,
        isSemantics(isButton: true, label: 'Try again', hasTapAction: true),
      );

      // A screen reader's double tap reaches the link.
      tester.semantics.tap(find.semantics.byLabel('Try again'));
      expect(taps, 1);
      handle.dispose();
    });
  });
}
