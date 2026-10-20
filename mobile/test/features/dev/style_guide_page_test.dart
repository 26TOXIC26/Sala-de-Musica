import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/dev/style_guide_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('describeColor', () {
    test('a solid color shows only its hex value', () {
      expect(describeColor(AppColors.actionPrimary), '#5FA8B3');
      expect(describeColor(AppColors.backgroundPage), '#0D0E11');
    });

    test('a see-through color also shows its opacity', () {
      expect(describeColor(AppColors.surfaceTealTint), '#5FA8B3 at 10%');
      expect(describeColor(AppColors.overlayDimmed), '#0D0E11 at 60%');
      expect(describeColor(AppColors.surfaceTransparent), '#0D0E11 at 0%');
    });
  });

  group('describeTextStyle', () {
    test('writes font, weight, size, line height and tracking', () {
      expect(
        describeTextStyle(AppText.title22),
        'Plus Jakarta Sans SemiBold · 22 px · line 28 · tracking -0.5',
      );
      expect(
        describeTextStyle(AppText.label),
        'Inter Medium · 12 px · line 16 · tracking 0.6',
      );
    });

    test('does not write the tracking when there is none', () {
      expect(
        describeTextStyle(AppText.body14),
        'Inter Regular · 14 px · line 22',
      );
    });

    test('writes Italic for an italic style', () {
      expect(
        describeTextStyle(AppText.title28Italic),
        'Plus Jakarta Sans SemiBold Italic · 28 px · line 36 · tracking -0.5',
      );
    });
  });

  testWidgets('the page lists every text style and every color', (
    tester,
  ) async {
    // A phone-sized window.
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.dark, home: const StyleGuidePage()),
    );

    // Every text style: the example, its Dart name, its numbers, its Figma name.
    for (final entry in AppText.all) {
      final why = entry.dartName;
      expect(find.text(entry.example), findsOneWidget, reason: why);
      expect(
        find.text('AppText.${entry.dartName}'),
        findsOneWidget,
        reason: why,
      );
      expect(
        find.text(describeTextStyle(entry.style)),
        findsOneWidget,
        reason: why,
      );
      expect(
        find.text('Figma: ${entry.figmaName}'),
        findsOneWidget,
        reason: why,
      );
    }

    // Every color: its Figma name and its value.
    for (final entry in AppColors.all) {
      expect(find.text(entry.name), findsOneWidget, reason: entry.name);
    }
    expect(
      find.text('#5FA8B3'),
      findsNWidgets(2),
    ); // action/primary, accent/cyan

    // A layout that does not fit would have thrown an error during the test.
    expect(tester.takeException(), isNull);
  });

  testWidgets('the page shows every button, the 4 states of the main ones', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.dark, home: const StyleGuidePage()),
    );

    // The title, and the label of every button of the design.
    expect(find.text('Buttons'), findsOneWidget);
    for (final label in [
      'Create account',
      'Invite a friend',
      'Accept',
      'Reject',
      'Follow',
      'Log out',
      'Change server address',
      'Google',
      'Facebook',
      'OR CONNECT WITH',
    ]) {
      expect(find.text(label), findsWidgets, reason: label);
    }

    // 5 buttons are shown in the 4 states (normal, pressed, disabled, loading):
    // Primary large and small, Secondary chip and danger, Google.
    for (final state in ['normal', 'pressed', 'disabled', 'loading']) {
      expect(find.text(state), findsNWidgets(5), reason: state);
    }
    // Each of them has a loading sample with a spinner.
    expect(find.byType(CircularProgressIndicator), findsNWidgets(5));

    expect(tester.takeException(), isNull);
  });
}
