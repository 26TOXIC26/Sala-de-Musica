import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/profile/profile_avatar.dart';
import 'package:app/shared/widgets/app_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

// The numbers come from the avatar of "Section - Profile Persona Card" of Figma
// (`1:1621`): 96 x 96, a ring of 4 with a gradient and a glow, a picture of 88,
// and a check of 24 (28 with its ring) at (72, 72).

Widget _page(Widget child) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(alignment: Alignment.topLeft, child: child),
    ),
  );
}

/// The circle with the gradient (the ring).
Finder get _ring => find.byWidgetPredicate(
  (widget) =>
      widget is DecoratedBox &&
      widget.decoration is BoxDecoration &&
      (widget.decoration as BoxDecoration).gradient != null,
);

/// The dark disc around the check, and the green disc inside it.
Finder _disc(Color color) => find.byWidgetPredicate(
  (widget) =>
      widget is DecoratedBox &&
      widget.decoration is BoxDecoration &&
      (widget.decoration as BoxDecoration).color == color &&
      (widget.decoration as BoxDecoration).shape == BoxShape.circle,
);

void main() {
  testWidgets('is 96 x 96', (tester) async {
    await tester.pumpWidget(_page(const ProfileAvatar()));

    expect(tester.getSize(find.byType(ProfileAvatar)), const Size(96, 96));
  });

  testWidgets('the ring: a circle with a gradient from the bottom left (cyan) '
      'through grey to the top right (light cyan)', (tester) async {
    await tester.pumpWidget(_page(const ProfileAvatar()));

    final decoration =
        tester.widget<DecoratedBox>(_ring).decoration as BoxDecoration;
    expect(decoration.shape, BoxShape.circle);
    final gradient = decoration.gradient! as LinearGradient;
    expect(gradient.begin, Alignment.bottomLeft);
    expect(gradient.end, Alignment.topRight);
    expect(gradient.colors, [
      AppColors.actionPrimary,
      AppColors.surfaceRaised,
      AppColors.statusWarning,
    ]);
    expect(gradient.stops, [0, 0.5, 1]);
    expect(tester.getRect(_ring), const Rect.fromLTWH(0, 0, 96, 96));
  });

  testWidgets('the cyan glow under the ring is the shadow of the design', (
    tester,
  ) async {
    await tester.pumpWidget(_page(const ProfileAvatar()));

    final decoration =
        tester.widget<DecoratedBox>(_ring).decoration as BoxDecoration;
    expect(decoration.boxShadow, AppShadows.avatarGlow);
  });

  testWidgets('the picture is 88 wide, 4 inside the ring', (tester) async {
    await tester.pumpWidget(_page(const ProfileAvatar()));

    expect(
      tester.getRect(find.byType(AppAvatar)),
      const Rect.fromLTWH(4, 4, 88, 88),
    );
  });

  testWidgets('without a picture the person is shown (the check stays)', (
    tester,
  ) async {
    await tester.pumpWidget(_page(const ProfileAvatar()));

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is SvgPicture &&
            widget.bytesLoader.toString().contains('user_round.svg'),
      ),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Email verified'), findsOneWidget);
  });

  group('the check', () {
    testWidgets('a dark ring of 28 at (70, 70), the 2 pixels of the ring '
        'stick out of the 96', (tester) async {
      await tester.pumpWidget(_page(const ProfileAvatar()));

      final ring = tester.getRect(_disc(AppColors.backgroundPage));
      expect(ring, const Rect.fromLTWH(70, 70, 28, 28));
    });

    testWidgets('a green disc of 14 in the middle, with the check of the '
        'file inside', (tester) async {
      await tester.pumpWidget(_page(const ProfileAvatar()));

      final green = tester.getRect(_disc(AppColors.statusSuccess));
      expect(green, const Rect.fromLTWH(77, 77, 14, 14));
      final check = tester.getRect(
        find.byWidgetPredicate(
          (widget) =>
              widget is SvgPicture &&
              widget.bytesLoader.toString().contains('check_small.svg'),
        ),
      );
      // The check is 7.46 x 5.69, in the middle of the green disc.
      expect(check.center.dx, closeTo(green.center.dx, 0.01));
      expect(check.center.dy, closeTo(green.center.dy, 0.01));
      expect(check.width, closeTo(7.46, 0.01));
    });

    testWidgets('is not cut at the edge of the 96 (the ring sticks out by 2)', (
      tester,
    ) async {
      await tester.pumpWidget(_page(const ProfileAvatar()));

      final stack = tester.widget<Stack>(
        find
            .descendant(
              of: find.byType(ProfileAvatar),
              matching: find.byType(Stack),
            )
            .first,
      );
      expect(stack.clipBehavior, Clip.none);
    });

    testWidgets('a screen reader says "Email verified"', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_page(const ProfileAvatar()));

      expect(find.bySemanticsLabel('Email verified'), findsOneWidget);
      handle.dispose();
    });
  });
}
