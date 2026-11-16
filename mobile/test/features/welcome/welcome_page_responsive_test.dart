import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_layout.dart';
import 'package:app/features/welcome/welcome_hero.dart';
import 'package:app/features/welcome/welcome_teaser_card.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:app/shared/widgets/secondary_button.dart';
import 'package:app/shared/widgets/social_button.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The Welcome page on every screen (bonus VI.1):
// - a phone keeps the Figma frame (`welcome_page_test.dart`);
// - a tablet held upright shows that frame in a column of 400 in the middle;
// - a wide window, or one too low for that frame (a phone held sideways, a
//   small window of a computer), puts the picture on the left, as high as the
//   window, and the rest in a column of 400 on the right, in the middle of its
//   height. Only the column scrolls, but its scroll view covers the window.

Future<void> _open(WidgetTester tester, Size window) async {
  await pumpApp(tester, location: AppRoutes.welcome, window: window);
}

Rect _hero(WidgetTester tester) => tester.getRect(find.byType(WelcomeHero));

/// The column of everything but the picture (the headline, the teaser card,
/// the buttons...).
Rect _column(WidgetTester tester) {
  return tester.getRect(
    find
        .ancestor(
          of: find.byType(WelcomeTeaserCard),
          matching: find.byType(Column),
        )
        .first,
  );
}

/// The 3 faces of the pill at the top right of the picture.
Finder get _faces => find.byWidgetPredicate(
  (widget) =>
      widget is Image &&
      widget.image is AssetImage &&
      (widget.image as AssetImage).assetName.contains('listener_'),
);

/// The buttons of the column are as wide as the column.
void _expectButtonsFill(WidgetTester tester, Rect column) {
  for (final button in [
    find.byType(PrimaryButton),
    find.byType(SecondaryButton),
    find.byType(SocialButton),
  ]) {
    final box = tester.getRect(button);
    expect(box.left, column.left);
    expect(box.width, column.width);
  }
}

void main() {
  setUpAll(loadAppFonts);

  group('side by side', () {
    // The window, the space around the two columns, and where the row of the
    // two columns is (at most 1240 x 880, in the middle).
    final cases = {
      const Size(1024, 768): const Rect.fromLTWH(40, 40, 944, 688),
      const Size(1440, 900): const Rect.fromLTWH(100, 48, 1240, 804),
      const Size(1920, 1080): const Rect.fromLTWH(340, 100, 1240, 880),
    };
    for (final MapEntry(key: window, value: row) in cases.entries) {
      testWidgets('${window.width.toInt()} x ${window.height.toInt()}: the '
          'picture as high as the row, the column of 400 beside it', (
        tester,
      ) async {
        await _open(tester, window);

        final hero = _hero(tester);
        expect(hero.left, row.left);
        expect(hero.top, row.top);
        expect(hero.height, row.height);
        // 48 between the picture and the column, which ends the row.
        final column = _column(tester);
        expect(column.width, AppLayout.accountMaxWidth);
        expect(column.left, hero.right + 48);
        expect(column.right, row.right);
        // The column is in the middle of the height of the row.
        expect(column.height, lessThan(row.height));
        expect(column.center.dy, closeTo(row.center.dy, 0.01));
        _expectButtonsFill(tester, column);
        // A wide picture has room for the 2 pills at its top.
        expect(_faces, findsNWidgets(3));
        // The scroll view of the column covers the whole window (the
        // picture too), so the wheel works everywhere and the scroll bar is
        // at the edge of the window.
        expect(
          tester.getRect(find.byType(SingleChildScrollView)),
          Offset.zero & window,
        );
        expect(tester.takeException(), isNull);
      });
    }

    // A tablet or a small window of a computer, too low for the picture above
    // Create account: side by side, with the small gaps of a phone held
    // sideways.
    for (final window in const [
      Size(800, 600),
      Size(700, 540),
      Size(600, 480),
    ]) {
      testWidgets('${window.width.toInt()} x ${window.height.toInt()}: too low '
          'for the tablet frame, so side by side; Create account is on the '
          'screen', (tester) async {
        await _open(tester, window);

        final hero = _hero(tester);
        expect(hero.left, 16);
        expect(hero.top, 16);
        expect(hero.height, window.height - 32);
        final column = _column(tester);
        expect(column.left, hero.right + AppLayout.columnGap);
        expect(column.right, window.width - 16);
        expect(column.width, greaterThanOrEqualTo(390 - 2 * 20));
        expect(column.width, lessThanOrEqualTo(AppLayout.accountMaxWidth));
        _expectButtonsFill(tester, column);
        expect(
          tester.getRect(find.byType(PrimaryButton)).bottom,
          lessThanOrEqualTo(window.height - 16),
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('a low window of a computer (1280 x 560): the column scrolls '
        'up to the edge of the window, not to the margin', (tester) async {
      await _open(tester, const Size(1280, 560));

      final column = _column(tester);
      expect(column.width, AppLayout.accountMaxWidth);
      // Higher than the window: it starts at the margin (48).
      expect(column.top, AppLayout.pagePadding(WindowSize.large));
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -60),
      );
      await tester.pumpAndSettle();

      // After a small scroll the column runs past the margin, to the top of
      // the window: nothing cuts it 48 pixels before the edge.
      expect(_column(tester).top, lessThan(0));
      expect(
        tester.getRect(find.byType(SingleChildScrollView)),
        Offset.zero & const Size(1280, 560),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('a phone held sideways (844 x 390): the same, with small '
        'gaps; only the column scrolls, the picture stays', (tester) async {
      await _open(tester, const Size(844, 390));

      final hero = _hero(tester);
      expect(hero, const Rect.fromLTWH(16, 16, 844 - 32 - 24 - 400, 390 - 32));
      final column = _column(tester);
      expect(column.width, AppLayout.accountMaxWidth);
      expect(column.left, hero.right + AppLayout.columnGap);
      // Higher than the window: it starts at the top, and scrolls.
      expect(column.top, 16);
      _expectButtonsFill(tester, column);

      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -2000),
      );
      await tester.pumpAndSettle();

      expect(_hero(tester), hero);
      final end = tester.getRect(
        find.text('Decentralized audio session encryption'),
      );
      expect(end.bottom, lessThanOrEqualTo(390 - 16));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a small phone held sideways (667 x 375): the picture keeps '
        'room for the place, and the first button is on the screen', (
      tester,
    ) async {
      await _open(tester, const Size(667, 375));

      // The picture: the pill of the place and 16 on each side. The column
      // takes the rest.
      final hero = _hero(tester);
      expect(hero.width, 16 + 216 + 16);
      expect(hero.width, lessThan(WelcomeHero.facesMinWidth));
      expect(_faces, findsNothing);
      final place = tester.getRect(
        find
            .ancestor(
              of: find.textContaining(
                'Brooklyn Sound Node',
                findRichText: true,
              ),
              matching: find.byType(ClipRRect),
            )
            .first,
      );
      expect(place.right, lessThanOrEqualTo(hero.right - 16));
      final column = _column(tester);
      expect(column.width, 667 - 32 - 24 - hero.width);
      expect(column.left, hero.right + AppLayout.columnGap);
      // The text keeps its 2 lines, so Create account fits above the bottom.
      expect(
        tester.getSize(find.textContaining('Democratic listening')).height,
        46,
      );
      expect(
        tester.getRect(find.byType(PrimaryButton)).bottom,
        lessThanOrEqualTo(375 - 16),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('a narrower phone held sideways (640 x 360): the column keeps '
        'the width of the phone frame, the picture drops its pills', (
      tester,
    ) async {
      await _open(tester, const Size(640, 360));

      final column = _column(tester);
      expect(column.width, 390 - 2 * 20);
      final hero = _hero(tester);
      expect(hero.width, 640 - 32 - 24 - column.width);
      expect(hero.width, lessThan(WelcomeHero.placeMinWidth));
      expect(
        find.textContaining('Brooklyn Sound Node', findRichText: true),
        findsNothing,
      );
      expect(_faces, findsNothing);
      // The logo stays.
      expect(find.text('Session Hub v2.4'), findsOneWidget);
      expect(
        tester.getSize(find.textContaining('Democratic listening')).height,
        46,
      );
      expect(
        tester.getRect(find.byType(PrimaryButton)).bottom,
        lessThanOrEqualTo(360 - 16),
      );
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('a tablet held upright (768 x 1024): the phone frame in a '
      'column of 400 in the middle', (tester) async {
    await _open(tester, const Size(768, 1024));

    const left = (768 - AppLayout.accountMaxWidth) / 2;
    final hero = _hero(tester);
    expect(hero.left, left);
    expect(hero.width, AppLayout.accountMaxWidth);
    expect(hero.height, WelcomeHero.phoneHeight);
    // The rest under the picture, 24 pixels from it, as wide.
    final column = _column(tester);
    expect(column.left, left);
    expect(column.width, AppLayout.accountMaxWidth);
    expect(
      tester.getRect(find.byType(WelcomeTeaserCard)).top,
      greaterThan(hero.bottom),
    );
    _expectButtonsFill(tester, column);
    // One scroll view, as wide as the window.
    expect(tester.getRect(find.byType(SingleChildScrollView)).width, 768);
    expect(tester.takeException(), isNull);
  });

  group('the pill of the faces', () {
    testWidgets('a phone of 320: hidden, so it does not cover the place', (
      tester,
    ) async {
      await _open(tester, const Size(320, 568));

      expect(_hero(tester).width, 280);
      expect(_faces, findsNothing);
      expect(
        find.textContaining('Brooklyn Sound Node', findRichText: true),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('a phone of 360: shown, beside the place', (tester) async {
      await _open(tester, const Size(360, 640));

      expect(_hero(tester).width, WelcomeHero.facesMinWidth);
      expect(_faces, findsNWidgets(3));
      final place = tester.getRect(
        find
            .ancestor(
              of: find.textContaining(
                'Brooklyn Sound Node',
                findRichText: true,
              ),
              matching: find.byType(ClipRRect),
            )
            .first,
      );
      final faces = tester.getRect(
        find.ancestor(of: _faces.first, matching: find.byType(ClipRRect)).first,
      );
      expect(faces.left - place.right, greaterThan(0));
    });

    testWidgets('a phone of 390 with bigger text: hidden, so it does not '
        'cover the wider place', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _open(tester, const Size(390, 844));

      final hero = _hero(tester);
      expect(hero.width, 350);
      expect(_faces, findsNothing);
      final place = tester.getRect(
        find
            .ancestor(
              of: find.textContaining(
                'Brooklyn Sound Node',
                findRichText: true,
              ),
              matching: find.byType(ClipRRect),
            )
            .first,
      );
      expect(place.right, lessThanOrEqualTo(hero.right - 16));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a phone of 390 with very big text: the place hides too, '
        'instead of running past the edge of the picture', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _open(tester, const Size(390, 844));

      expect(_faces, findsNothing);
      expect(
        find.textContaining('Brooklyn Sound Node', findRichText: true),
        findsNothing,
      );
      // The logo stays.
      expect(find.text('Session Hub v2.4'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
