import 'package:app/app/theme/app_colors.dart';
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

  testWidgets('the page lists every color with its Figma name and value', (
    tester,
  ) async {
    // A phone-sized window.
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.dark, home: const StyleGuidePage()),
    );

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
}
