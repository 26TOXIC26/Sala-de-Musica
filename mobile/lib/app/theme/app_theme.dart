import 'package:flutter/material.dart';

import 'app_colors.dart';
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

  /// The dark theme. It is the only one: the design has no light mode.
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
