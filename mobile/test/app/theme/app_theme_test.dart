import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/app/theme/app_theme.dart';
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

  test('the dark theme gives Material widgets the text styles of Figma', () {
    final theme = AppTheme.dark;

    // `bodyMedium` is the normal text, `titleLarge` is the title of the top bar.
    expect(theme.textTheme.bodyMedium, AppText.body14);
    expect(theme.textTheme.titleLarge, AppText.title18);
    expect(theme.textTheme.labelSmall, AppText.label);
  });
}
