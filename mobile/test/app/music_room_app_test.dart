import 'package:app/app/router/main_shell.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_layout.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/data/theme_controller.dart';
import 'package:app/features/home/home_page.dart';
import 'package:app/shared/widgets/app_bottom_bar.dart';
import 'package:app/shared/widgets/app_side_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';
import '../helpers/recording_action_log.dart';

void main() {
  testWidgets('the app opens on the Home tab', (tester) async {
    await pumpApp(tester);

    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('the app uses the dark theme with the Figma colors', (
    tester,
  ) async {
    await pumpApp(tester);

    final context = tester.element(find.byType(HomePage));
    expect(Theme.of(context).scaffoldBackgroundColor, AppColors.backgroundPage);
  });

  // Bonus VI.1: the app fills a wide window (no phone column with black sides any
  // more); the frame of the tabs shows them on the side.
  testWidgets(
    'light mode: the filter and the light theme come in the same frame, '
    'so the pictures never show turned colors',
    (tester) async {
      await pumpApp(tester);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(MainShell)),
      );
      expect(
        Theme.of(tester.element(find.byType(MainShell))).brightness,
        Brightness.dark,
      );

      container.read(themeControllerProvider.notifier).setMode(ThemeMode.light);
      await tester.pump();

      // One frame later (no wait for an animation): the theme is light, and the filter
      // is over the app.
      expect(
        Theme.of(tester.element(find.byType(MainShell))).brightness,
        Brightness.light,
      );
      final filter = tester.widget<ColorFiltered>(
        find
            .ancestor(
              of: find.byType(MainShell),
              matching: find.byType(ColorFiltered),
            )
            .first,
      );
      expect(
        filter.colorFilter,
        const ColorFilter.matrix(AppTheme.lightColorFilterMatrix),
      );
    },
  );

  testWidgets('on a wide window the app fills the whole window', (
    tester,
  ) async {
    await pumpApp(tester, window: const Size(1200, 800));

    expect(tester.getSize(find.byType(MainShell)), const Size(1200, 800));
    expect(find.byType(AppSideNavigation), findsOneWidget);
    expect(find.byType(AppBottomBar), findsNothing);
  });

  testWidgets('on a phone the app fills the screen, with the bottom bar', (
    tester,
  ) async {
    await pumpApp(tester, window: const Size(390, 844));

    expect(tester.getSize(find.byType(MainShell)), const Size(390, 844));
    expect(find.byType(AppBottomBar), findsOneWidget);
    expect(find.byType(AppSideNavigation), findsNothing);
  });

  testWidgets('a short message (snack bar) keeps the width of a sheet on a '
      'wide window, and the width of the screen on a phone', (tester) async {
    Future<double> snackWidth(Size window) async {
      await pumpApp(tester, window: window);
      ScaffoldMessenger.of(tester.element(find.byType(HomePage)))
          .showSnackBar(const SnackBar(content: Text('Saved.')));
      await tester.pumpAndSettle();
      // The card of the message (the SnackBar widget itself spans the window).
      final width = tester
          .getSize(
            find
                .descendant(
                  of: find.byType(SnackBar),
                  matching: find.byType(Material),
                )
                .first,
          )
          .width;
      ScaffoldMessenger.of(tester.element(find.byType(HomePage)))
          .removeCurrentSnackBar();
      await tester.pumpAndSettle();
      return width;
    }

    expect(await snackWidth(const Size(1440, 900)), AppLayout.sheetMaxWidth);
    expect(await snackWidth(const Size(390, 844)), lessThan(390));
  });

  testWidgets(
    'the opening of the app is written once in the log of the backend (subject V.6)',
    (tester) async {
      final log = RecordingActionLog();
      await pumpApp(tester, overrides: [log.asOverride]);
      // The app draws itself again: the opening is not logged again.
      await tester.pump(const Duration(seconds: 1));

      expect(log.names, ['app.open']);
    },
  );

  testWidgets('a change of the look in the app is logged', (tester) async {
    final log = RecordingActionLog();
    await pumpApp(tester, overrides: [log.asOverride]);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(HomePage)),
    );

    container.read(themeControllerProvider.notifier).toggle();
    await tester.pump();

    expect(log.names, ['app.open', 'settings.theme']);
  });
}
