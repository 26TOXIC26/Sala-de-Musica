import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the dark theme uses the colors of Figma', () {
    final theme = AppTheme.dark;

    expect(theme.brightness, Brightness.dark);
    expect(theme.scaffoldBackgroundColor, AppColors.backgroundPage);
    expect(theme.colorScheme.primary, AppColors.actionPrimary);
    expect(theme.colorScheme.onPrimary, AppColors.textOnPrimary);
    expect(theme.colorScheme.surface, AppColors.surfaceCard);
    expect(theme.colorScheme.onSurface, AppColors.textPrimary);
  });

  test('controls have the same size on a phone and on a computer', () {
    // By default Flutter uses a smaller "compact" size on a computer. The
    // design has fixed sizes, so the theme asks for the normal size.
    for (final platform in [TargetPlatform.android, TargetPlatform.linux]) {
      debugDefaultTargetPlatformOverride = platform;
      try {
        expect(AppTheme.dark.visualDensity, VisualDensity.standard);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    }
  });

  test('a snack bar looks like a card of the app (the design has none)', () {
    final snackBar = AppTheme.dark.snackBarTheme;

    expect(snackBar.backgroundColor, AppColors.surfaceCard);
    expect(snackBar.contentTextStyle, AppText.body14);
    expect(snackBar.behavior, SnackBarBehavior.floating);
    expect(
      snackBar.shape,
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  });

  test('the dark theme gives Material widgets the text styles of Figma', () {
    final theme = AppTheme.dark;

    // `bodyMedium` is the normal text, `titleLarge` is the title of the top bar.
    expect(theme.textTheme.bodyMedium, AppText.body14);
    expect(theme.textTheme.titleLarge, AppText.title18);
    expect(theme.textTheme.labelSmall, AppText.label);
  });
}
