import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_layout.dart';
import 'app_text.dart';

/// The look of the whole app.
///
/// A `ThemeData` is a box of default colors, fonts and shapes. Every widget
/// (a button, a text, a page...) asks the theme: "which color should I use?".
/// So when we set the theme once, the whole app follows.
///
/// The colors come from `AppColors`, the text styles from `AppText`.
class AppTheme {
  // This class only holds the theme, so nobody should make an object of it.
  AppTheme._();

  /// The color matrix that turns Dark Mode into Light Mode:
  /// - Backgrounds become clean, bright light gray/white
  /// - Cards become clean, elevated light surfaces
  /// - Texts become sharp, accessible dark charcoal
  /// - Action/Cyan remains rich ocean teal (never turns rusty brown!)
  /// - Success status remains rich forest green (never turns purple!)
  /// - Warning status remains warm amber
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

  /// The exact inverse matrix of [lightColorFilterMatrix] used to preserve
  /// original colors for photos, album artwork and logos.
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

  /// The light theme.
  ///
  /// Uses the same Figma structure and styles as [dark] with [Brightness.light].
  static ThemeData get light {
    return dark.copyWith(brightness: Brightness.light);
  }

  /// The dark theme.
  ///
  /// It is a getter and not a stored value on purpose: Flutter asks for it
  /// again after a hot reload, so a change here shows up without a restart.
  static ThemeData get dark {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      // The design has fixed sizes. By default Flutter makes controls smaller
      // on a computer or in Chrome ("compact"), so we ask for the normal size
      // everywhere.
      visualDensity: VisualDensity.standard,
      // The page behind everything.
      scaffoldBackgroundColor: AppColors.backgroundPage,
      // The text styles of Figma. Material widgets (the top bar, buttons, text
      // fields...) take their text style from here.
      textTheme: AppText.textTheme,
      // A short message at the bottom (a snack bar), in the look of a card. The
      // design has none, so this is ours: the Welcome page uses it for a problem
      // of Google, because it has no place for a banner.
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surfaceCard,
        contentTextStyle: AppText.body14,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      // A sheet that comes up from the bottom (Change password, 2.3). Figma: the
      // card color, round top corners of 24, no shadow and no line; the page
      // behind it is covered by the dimmed layer (`overlay/dimmed`: the page color
      // at 60%).
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: AppColors.surfaceCard,
        modalBackgroundColor: AppColors.surfaceCard,
        modalBarrierColor: AppColors.overlayDimmed,
        elevation: 0,
        modalElevation: 0,
        surfaceTintColor: AppColors.surfaceTransparent,
        shadowColor: AppColors.surfaceTransparent,
        // The corners cut what is inside the sheet (a field, a picture).
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        // On a wide window the sheet stays in the middle, at most this wide
        // (a phone is narrower, so there it keeps the whole width).
        constraints: const BoxConstraints(maxWidth: AppLayout.sheetMaxWidth),
      ),
      // `ColorScheme` is the small set of main colors that Material widgets use.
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
