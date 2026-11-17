import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_layout.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/app_image.dart';
import 'package:app/shared/widgets/app_side_navigation.dart';
import 'package:app/shared/widgets/app_tabs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The tabs on the side of a wide window (bonus VI.1): a rail (medium window) or the
// wide side bar with the name of the app (expanded and large windows).

Future<void> _show(
  WidgetTester tester, {
  bool extended = false,
  int currentIndex = 0,
  ValueChanged<int>? onTap,
}) async {
  tester.view.physicalSize = const Size(1200, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppSideNavigation(
              currentIndex: currentIndex,
              extended: extended,
              onTap: onTap ?? (_) {},
            ),
            const Expanded(child: SizedBox()),
          ],
        ),
      ),
    ),
  );
}

Finder get _bar => find.byType(AppSideNavigation);

Color? _labelColor(WidgetTester tester, String label) =>
    tester.widget<Text>(find.text(label)).style?.color;

/// The box of the tab with the word [label] (its color, and the line over it).
AnimatedContainer _tab(WidgetTester tester, String label) =>
    tester.widget<AnimatedContainer>(
      find
          .ancestor(
            of: find.text(label),
            matching: find.byType(AnimatedContainer),
          )
          .first,
    );

Color? _tint(WidgetTester tester, String label) =>
    (_tab(tester, label).decoration! as BoxDecoration).color;

Color? _line(WidgetTester tester, String label) =>
    ((_tab(tester, label).foregroundDecoration! as BoxDecoration).border!
            as Border)
        .top
        .color;

void main() {
  setUpAll(loadAppFonts);

  test('the same 4 tabs as the bottom bar, in the same order', () {
    expect(appTabs.map((tab) => tab.label), [
      'Home',
      'Events',
      'Playlists',
      'Profile',
    ]);
  });

  group('the rail', () {
    testWidgets('is 88 wide and as high as the window', (tester) async {
      await _show(tester);

      expect(tester.getRect(_bar), const Rect.fromLTWH(0, 0, 88, 800));
    });

    testWidgets('has the 4 names under their icons, and no name of the app', (
      tester,
    ) async {
      await _show(tester);

      for (final tab in appTabs) {
        expect(find.text(tab.label), findsOneWidget);
        final icon = find.byWidgetPredicate(
          (w) =>
              w is SvgPicture &&
              (w.bytesLoader as SvgAssetLoader).assetName == tab.icon,
        );
        expect(icon, findsOneWidget, reason: tab.icon);
        expect(
          tester.getCenter(icon).dy,
          lessThan(tester.getCenter(find.text(tab.label)).dy),
          reason: 'the icon is above its name',
        );
      }
      expect(find.text('Sala de Musica'), findsNothing);
    });

    testWidgets('each tab is 64 high and as wide as the rail minus 8 on each '
        'side', (tester) async {
      await _show(tester);

      final home = tester.getRect(
        find.ancestor(of: find.text('Home'), matching: find.byType(InkWell)),
      );
      expect(home.width, 88 - 16);
      expect(home.height, 64);
    });
  });

  testWidgets(
    'the bar is a shade lighter than the page, with a thin line on its '
    'right',
    (tester) async {
      await _show(tester);

      final bar = tester.widget<DecoratedBox>(
        find.descendant(of: _bar, matching: find.byType(DecoratedBox)).first,
      );
      final decoration = bar.decoration as BoxDecoration;
      expect(decoration.color, AppColors.surfaceTextField);
      expect(
        (decoration.border! as Border).right.color,
        AppColors.borderSubtle,
      );
    },
  );

  group('the wide side bar', () {
    testWidgets('is 248 wide with the name of the app on top', (tester) async {
      await _show(tester, extended: true);

      expect(tester.getSize(_bar).width, AppLayout.sideBarWidth);
      expect(find.text('Sala de Musica'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Sala de Musica')).dy,
        lessThan(tester.getTopLeft(find.text('Home')).dy),
      );
    });

    testWidgets('the logo of the app is in a round-cornered tile with a thin '
        'line, next to the name', (tester) async {
      await _show(tester, extended: true);

      final logo = find.byType(AppImage);
      expect(logo, findsOneWidget);
      expect(
        tester.widget<AppImage>(logo).image,
        const ResizeImage(
          AssetImage('assets/images/logo_mark.png'),
          width: 120,
        ),
      );
      // A tile of 40.
      expect(tester.getSize(logo), const Size(40, 40));
      expect(
        tester.getRect(logo).right,
        lessThan(tester.getTopLeft(find.text('Sala de Musica')).dx),
      );
    });

    testWidgets('the open tab has a small teal mark on its left, the others '
        'have none', (tester) async {
      await _show(tester, extended: true, currentIndex: 1);

      Color? mark(String label) {
        final tab = find.ancestor(
          of: find.text(label),
          matching: find.byType(Stack),
        );
        final container = tester.widget<AnimatedContainer>(
          find
              .descendant(
                of: tab.first,
                matching: find.byType(AnimatedContainer),
              )
              .first,
        );
        return (container.decoration! as BoxDecoration).color;
      }

      expect(mark('Events'), AppColors.actionPrimary);
      expect(mark('Home'), AppColors.surfaceTransparent);
    });

    testWidgets('each tab is a row of 48: the icon, then its name beside it', (
      tester,
    ) async {
      await _show(tester, extended: true);

      final row = tester.getRect(
        find.ancestor(of: find.text('Events'), matching: find.byType(InkWell)),
      );
      expect(row.height, 48);
      expect(row.width, 248 - 32);
      final name = tester.getRect(find.text('Events'));
      expect(name.left, greaterThan(row.left + 24));
      expect(name.center.dy, closeTo(row.center.dy, 1));
    });
  });

  for (final extended in [false, true]) {
    final kind = extended ? 'side bar' : 'rail';

    testWidgets('$kind: the open tab is cyan on a cyan tint, the others soft '
        'grey', (tester) async {
      await _show(tester, extended: extended, currentIndex: 2);

      expect(_labelColor(tester, 'Playlists'), AppColors.actionPrimary);
      for (final other in ['Home', 'Events', 'Profile']) {
        expect(_labelColor(tester, other), AppColors.textSoft, reason: other);
      }
      expect(_tint(tester, 'Playlists'), AppColors.surfaceTealTint);
      expect(_tint(tester, 'Home'), AppColors.surfaceTransparent);
      // The thin teal line is only round the open tab.
      expect(
        _line(tester, 'Playlists'),
        AppColors.actionPrimary.withValues(alpha: 0.28),
      );
      expect(_line(tester, 'Home'), AppColors.surfaceTransparent);
    });

    testWidgets('$kind: a tap gives the number of the tab', (tester) async {
      final taps = <int>[];
      await _show(tester, extended: extended, onTap: taps.add);

      for (final label in ['Profile', 'Home', 'Events']) {
        await tester.tap(find.text(label));
      }

      expect(taps, [3, 0, 1]);
    });

    testWidgets('$kind: a screen reader hears each tab as a button, and the '
        'open one as selected', (tester) async {
      final handle = tester.ensureSemantics();
      await _show(tester, extended: extended, currentIndex: 1);

      expect(
        tester.getSemantics(find.bySemanticsLabel('Events')),
        matchesSemantics(
          label: 'Events',
          isButton: true,
          isSelected: true,
          hasSelectedState: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Home')),
        matchesSemantics(
          label: 'Home',
          isButton: true,
          hasSelectedState: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });
  }
}
