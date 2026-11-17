import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/app_avatar.dart';
import 'package:app/shared/widgets/app_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The numbers come from the Figma frame "Header" of the Profile page (`1:1844`):
// 390 x 64, 20 at the sides; "Music Room" at (20, 12), 24 high; the name of the
// page under it, 16 high; the picture of 32 at the right edge.

Widget _page(Widget header, {double width = 390}) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: width, child: header),
      ),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('is 64 high and as wide as the space it has', (tester) async {
    await tester.pumpWidget(_page(const AppHeader(title: 'Profile')));

    expect(tester.getSize(find.byType(AppHeader)), const Size(390, 64));
    await tester.pumpWidget(
      _page(const AppHeader(title: 'Profile'), width: 320),
    );
    expect(tester.getSize(find.byType(AppHeader)), const Size(320, 64));
  });

  testWidgets(
    'the name of the app is at (20, 12) and the page name at (20, 36)',
    (tester) async {
      await tester.pumpWidget(_page(const AppHeader(title: 'Profile')));

      final brand = tester.getRect(find.text('Sala de Musica'));
      expect(brand.left, 20);
      expect(brand.top, 12);
      expect(brand.height, 24);
      final page = tester.getRect(find.text('Profile'));
      expect(page.left, 20);
      expect(page.top, 36);
      expect(page.height, 16);
    },
  );

  testWidgets('the name of the app is Plus Jakarta Sans SemiBold 18, the page '
      'name is Inter Medium 12 in the soft color', (tester) async {
    await tester.pumpWidget(_page(const AppHeader(title: 'Profile')));

    final brand = tester.widget<Text>(find.text('Sala de Musica')).style!;
    expect(brand.fontFamily, AppText.titleFont);
    expect(brand.fontSize, 18);
    expect(brand.fontWeight, FontWeight.w600);
    expect(brand.height, closeTo(24 / 18, 0.001));
    expect(brand.letterSpacing, -0.45);
    expect(brand.color, AppColors.textPrimary);

    final page = tester.widget<Text>(find.text('Profile')).style!;
    expect(page.fontFamily, AppText.bodyFont);
    expect(page.fontSize, 12);
    expect(page.fontWeight, FontWeight.w500);
    expect(page.height, closeTo(16 / 12, 0.001));
    expect(page.letterSpacing, 0.24);
    expect(page.color, AppColors.textSoft);
  });

  testWidgets('a green dot of 8 follows the name of the app (10.56 after it), '
      'in the middle of its line', (tester) async {
    await tester.pumpWidget(_page(const AppHeader(title: 'Profile')));

    final brand = tester.getRect(find.text('Sala de Musica'));
    final dotFinder = find.byWidgetPredicate(
      (widget) =>
          widget is DecoratedBox &&
          widget.decoration is BoxDecoration &&
          (widget.decoration as BoxDecoration).shape == BoxShape.circle,
    );
    expect(dotFinder, findsOneWidget);
    final dot = tester.getRect(dotFinder);
    expect(dot.size, const Size(8, 8));
    expect(dot.left, closeTo(brand.right + 10.56, 0.01));
    // 8 pixels down in a line of 24: the middle.
    expect(dot.center.dy, brand.center.dy);
    expect(
      (tester.widget<DecoratedBox>(dotFinder).decoration as BoxDecoration)
          .color,
      AppColors.statusSuccess,
    );
  });

  testWidgets('the widget on the right ends 20 from the edge, in the middle', (
    tester,
  ) async {
    await tester.pumpWidget(
      _page(const AppHeader(title: 'Profile', trailing: AppAvatar(size: 32))),
    );

    expect(
      tester.getRect(find.byType(AppAvatar)),
      const Rect.fromLTWH(338, 16, 32, 32),
    );
  });

  testWidgets('without a widget on the right nothing is there', (tester) async {
    await tester.pumpWidget(_page(const AppHeader(title: 'Profile')));

    expect(find.byType(AppAvatar), findsNothing);
  });

  testWidgets('a page name that is too long ends with "…" and does not push '
      'the picture', (tester) async {
    await tester.pumpWidget(
      _page(
        const AppHeader(
          title: 'A very very very very very very very long page name',
          trailing: AppAvatar(size: 32),
        ),
        width: 240,
      ),
    );

    expect(tester.takeException(), isNull);
    expect(tester.getRect(find.byType(AppAvatar)).right, 220);
    final page = tester.widget<Text>(find.textContaining('A very very'));
    expect(page.overflow, TextOverflow.ellipsis);
    expect(page.maxLines, 1);
  });
}
