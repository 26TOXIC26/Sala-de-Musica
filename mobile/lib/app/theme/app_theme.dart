import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_layout.dart';
import 'app_text.dart';

class AppTheme {
  AppTheme._();

  static const List<double> lightColorFilterMatrix = <double>[
    1.0551,
    -1.7682,
    -0.3578,
    0.0000,
    279.4634,
    -0.7071,
    0.9667,
    -1.3382,
    0.0000,
    280.7063,
    -0.7050,
    -0.6681,
    0.3093,
    0.0000,
    276.7700,
    0.0000,
    0.0000,
    0.0000,
    1.0000,
    0.0000,
  ];

  static const List<double> lightColorFilterInverseMatrix = <double>[
    0.1922,
    -0.2539,
    -0.8761,
    0.0000,
    260.0302,
    -0.3754,
    -0.0239,
    -0.5378,
    0.0000,
    260.4908,
    -0.3728,
    -0.6304,
    0.0744,
    0.0000,
    260.5406,
    0.0000,
    0.0000,
    0.0000,
    1.0000,
    0.0000,
  ];

  static ThemeData get light {
    return dark.copyWith(brightness: Brightness.light);
  }

  static ThemeData get dark {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      visualDensity: VisualDensity.standard,
      scaffoldBackgroundColor: AppColors.backgroundPage,
      textTheme: AppText.textTheme,
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surfaceCard,
        contentTextStyle: AppText.body14,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: AppColors.surfaceCard,
        modalBackgroundColor: AppColors.surfaceCard,
        modalBarrierColor: AppColors.overlayDimmed,
        elevation: 0,
        modalElevation: 0,
        surfaceTintColor: AppColors.surfaceTransparent,
        shadowColor: AppColors.surfaceTransparent,
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        constraints: const BoxConstraints(maxWidth: AppLayout.sheetMaxWidth),
      ),
      colorScheme: const ColorScheme.dark(
        primary: AppColors.actionPrimary,
        onPrimary: AppColors.textOnPrimary,
        secondary: AppColors.accentCyan,
        onSecondary: AppColors.textOnPrimary,
        tertiary: AppColors.statusSuccess,
        onTertiary: AppColors.textOnSuccess,
        error: AppColors.textError,
        onError: AppColors.textOnPrimary,
        errorContainer: AppColors.surfaceError,
        onErrorContainer: AppColors.textError,
        surface: AppColors.surfaceCard,
        onSurface: AppColors.textPrimary,
        onSurfaceVariant: AppColors.textSoft,
        surfaceContainerHighest: AppColors.surfaceRaised,
        outline: AppColors.textMuted,
      ),
    );
  }
}
