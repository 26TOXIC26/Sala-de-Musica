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
/// They started as a copy of the color variables in Figma (the collection
/// "Music Room — Colors"). The Figma name `surface/card` is written
/// `AppColors.surfaceCard` in Dart: no slash, and the next word starts with
/// a capital letter.
///
/// **The palette of Sala de Musica (2026-11-17):** the page stays `#0D0E11` and the main
/// color is the teal `#64ABB6`. The surfaces are four steps of one cool dark gray that go
/// up from the page: the text field (`#141619`), the surface of a chip or a tile
/// (`#1B1D21`), the elevated surface of a card (`#22252A`) and the raised one
/// (`#2B2F35`: a track, an avatar, a thing that is pressed). A thin line (`#292D32`,
/// [borderSubtle]) marks the edge of a card. The texts are `#F1F3F4`, `#A5ADB2` and a muted
/// `#8A959B`. (The muted one is a little lighter than the `#737D83` that was first
/// suggested: that one is under 4.5:1 on a card, in light mode too.)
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

  static const Color surfaceCard = Color(0xFF22252A);
  static const Color surfaceTextField = Color(0xFF141619);
  static const Color surfaceChip = Color(0xFF1B1D21);
  static const Color surfaceRaised = Color(0xFF2B2F35);
  static const Color surfaceError = Color(0xFF17343B);

  // --- border ---

  /// The thin line (1 pixel) around a card, a tile, a button of the top bar: it gives
  /// an edge to a dark surface on the dark page, in light mode too.
  static const Color borderSubtle = Color(0xFF292D32);

  // --- text ---

  static const Color textPrimary = Color(0xFFF1F3F4);
  static const Color textSoft = Color(0xFFA5ADB2);
  static const Color textMuted = Color(0xFF8A959B);
  static const Color textOnSuccess = Color(0xFF113816);
  static const Color textError = Color(0xFFA9DCE5);

  /// The same value as [statusWarning], but a separate color in Figma.
  static const Color textWarning = Color(0xFF8FC7D1);

  // --- action and status ---

  /// The main color: buttons, links, the active tab.
  static const Color actionPrimary = Color(0xFF64ABB6);
  static const Color statusSuccess = Color(0xFFA5D2A2);
  static const Color statusWarning = Color(0xFF8FC7D1);

  // --- brand: the Google logo ---

  static const Color brandGoogleRed = Color(0xFFEA4335);
  static const Color brandGoogleBlue = Color(0xFF4285F4);
  static const Color brandGoogleYellow = Color(0xFFFBBC05);
  static const Color brandGoogleGreen = Color(0xFF34A853);

  // --- colors of the Profile frame that are not Figma variables ---
  // The Profile frame (`1:1569`) is one of the original frames: it has these two
  // greens as plain values, with no variable. They are not in [all] on purpose.

  /// The deep green behind the icon and the pill *Friends Only*.
  static const Color surfaceSuccessDeep = Color(0xFF284F2A);

  /// The soft green of the icon and the text on [surfaceSuccessDeep].
  static const Color textSuccessSoft = Color(0xFF94C091);

  /// The solid red of the strip *You're offline* at the top of the app (the palette of Figma has
  /// no red: its error colors are teal, and a strip that says that the connection is lost must be
  /// red). White text on it is 6.5 to 1. It is not in [all]: it is not a variable of Figma.
  static const Color statusOffline = Color(0xFFB3261E);

  /// The solid green of the strip *Back online* (white text on it is 5.3 to 1).
  static const Color statusOnline = Color(0xFF1F7A3A);

  /// The white of the text on [statusOffline] and [statusOnline].
  static const Color textOnStatus = Color(0xFFFFFFFF);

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
    const FigmaColor('border/subtle', borderSubtle),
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
