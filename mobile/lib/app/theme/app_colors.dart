import 'package:flutter/material.dart';

/// One color of the design: its name in Figma and its value in Dart.
class FigmaColor {
  const FigmaColor(this.name, this.color);

  /// The name in Figma, for example `surface/card`.
  final String name;

  /// The same color in Dart.
  final Color color;
}

/// All the colors of the app.
///
/// They are a copy of the color variables in Figma (the collection
/// "Music Room — Colors"). The Figma name `surface/card` is written
/// `AppColors.surfaceCard` in Dart: no slash, and the next word starts with
/// a capital letter.
///
/// Rule: never write a color like `Color(0xFF292A2D)` inside a screen.
/// Use a name from this class. Then one change here changes the whole app.
class AppColors {
  // This class only holds colors, so nobody should make an object of it.
  AppColors._();

  // --- background ---

  /// The page behind everything.
  static const Color backgroundPage = Color(0xFF0D0E11);

  // --- surface: cards, text fields, chips ---

  static const Color surfaceCard = Color(0xFF292A2D);
  static const Color surfaceTextField = Color(0xFF1B1B1F);
  static const Color surfaceChip = Color(0xFF1F1F23);
  static const Color surfaceRaised = Color(0xFF343538);
  static const Color surfaceError = Color(0xFF17343B);

  // --- text ---

  static const Color textPrimary = Color(0xFFE3E2E6);
  static const Color textSoft = Color(0xFFBBC6CA);
  static const Color textMuted = Color(0xFF8C9DA3);
  static const Color textOnSuccess = Color(0xFF113816);
  static const Color textError = Color(0xFFA9DCE5);

  /// The same value as [statusWarning], but a separate color in Figma.
  static const Color textWarning = Color(0xFF8FC7D1);

  // --- action and status ---

  /// The main color: buttons, links, the active tab.
  static const Color actionPrimary = Color(0xFF5FA8B3);
  static const Color statusSuccess = Color(0xFFA5D2A2);
  static const Color statusWarning = Color(0xFF8FC7D1);

  // --- brand: the Google logo ---

  static const Color brandGoogleRed = Color(0xFFEA4335);
  static const Color brandGoogleBlue = Color(0xFF4285F4);
  static const Color brandGoogleYellow = Color(0xFFFBBC05);
  static const Color brandGoogleGreen = Color(0xFF34A853);

  // --- a color that is not in Figma ---
  // It is not in [all] on purpose. It only exists on a computer screen.

  /// The black on the two sides of the phone-sized column (see `PhoneColumn`).
  static const Color computerSides = Color(0xFF000000);

  // --- colors of the Profile frame that are not Figma variables ---
  // The Profile frame (`1:1569`) is one of the original frames: it has these two
  // greens as plain values, with no variable. They are not in [all] on purpose.

  /// The deep green behind the icon and the pill *Friends Only*.
  static const Color surfaceSuccessDeep = Color(0xFF284F2A);

  /// The soft green of the icon and the text on [surfaceSuccessDeep].
  static const Color textSuccessSoft = Color(0xFF94C091);

  // --- colors of the Create Room frame that are not Figma variables ---
  // The frame (`1:1098`) draws the radio buttons of the browser: a white disc with a
  // gray line. They are not in [all] on purpose.

  /// The white of a radio button that is off (and the disc behind the dot that is on).
  static const Color radioFill = Color(0xFFFFFFFF);

  /// The gray line of a radio button that is off.
  static const Color radioLine = Color(0xFF767676);

  // --- a color that is only a copy of another color ---
  // In Figma these two "point" to another color (an alias).

  /// The text on a primary button. In Figma it points to `background/page`.
  static const Color textOnPrimary = backgroundPage;

  /// In Figma it points to `action/primary`.
  static const Color accentCyan = actionPrimary;

  // --- colors with transparency ---
  // In Figma each of them points to another color and sets an opacity.
  // We do the same with `withValues(alpha: ...)`. They are getters and not
  // constants, because `withValues` runs when we ask for the color.

  static Color get surfaceTealTint => actionPrimary.withValues(alpha: 0.10);
  static Color get surfaceSuccessTint => statusSuccess.withValues(alpha: 0.10);
  static Color get surfaceWarningTint => statusWarning.withValues(alpha: 0.15);
  static Color get surfaceTransparent => backgroundPage.withValues(alpha: 0);
  static Color get overlayDimmed => backgroundPage.withValues(alpha: 0.60);
  static Color get effectTealGlow => actionPrimary.withValues(alpha: 0.20);

  /// Every color above, with its Figma name. The style guide page and the
  /// tests use this list.
  ///
  /// It is a getter, so Flutter reads the list again after a hot reload.
  ///
  /// Figma also has helper variables with names like `action/primary/opacity-30`
  /// (the same color with 30% opacity). We do not copy them: in Dart we write
  /// `AppColors.actionPrimary.withValues(alpha: 0.3)`.
  static List<FigmaColor> get all => [
    const FigmaColor('background/page', backgroundPage),
    const FigmaColor('surface/card', surfaceCard),
    const FigmaColor('surface/text-field', surfaceTextField),
    const FigmaColor('surface/chip', surfaceChip),
    const FigmaColor('surface/raised', surfaceRaised),
    const FigmaColor('surface/error', surfaceError),
    FigmaColor('surface/teal-tint', surfaceTealTint),
    FigmaColor('surface/success-tint', surfaceSuccessTint),
    FigmaColor('surface/warning-tint', surfaceWarningTint),
    FigmaColor('surface/transparent', surfaceTransparent),
    const FigmaColor('text/primary', textPrimary),
    const FigmaColor('text/soft', textSoft),
    const FigmaColor('text/muted', textMuted),
    const FigmaColor('text/on-primary', textOnPrimary),
    const FigmaColor('text/on-success', textOnSuccess),
    const FigmaColor('text/error', textError),
    const FigmaColor('text/warning', textWarning),
    const FigmaColor('action/primary', actionPrimary),
    const FigmaColor('accent/cyan', accentCyan),
    const FigmaColor('status/success', statusSuccess),
    const FigmaColor('status/warning', statusWarning),
    FigmaColor('overlay/dimmed', overlayDimmed),
    FigmaColor('effect/teal-glow', effectTealGlow),
    const FigmaColor('brand/google-red', brandGoogleRed),
    const FigmaColor('brand/google-blue', brandGoogleBlue),
    const FigmaColor('brand/google-yellow', brandGoogleYellow),
    const FigmaColor('brand/google-green', brandGoogleGreen),
  ];
}
