import 'package:flutter/material.dart';

class FigmaColor {
  const FigmaColor(this.name, this.color);

  final String name;

  final Color color;
}

class AppColors {
  AppColors._();

  static const Color backgroundPage = Color(0xFF0D0E11);

  static const Color surfaceCard = Color(0xFF22252A);
  static const Color surfaceTextField = Color(0xFF141619);
  static const Color surfaceChip = Color(0xFF1B1D21);
  static const Color surfaceRaised = Color(0xFF2B2F35);
  static const Color surfaceError = Color(0xFF17343B);

  static const Color borderSubtle = Color(0xFF292D32);

  static const Color textPrimary = Color(0xFFF1F3F4);
  static const Color textSoft = Color(0xFFA5ADB2);
  static const Color textMuted = Color(0xFF8A959B);
  static const Color textOnSuccess = Color(0xFF113816);
  static const Color textError = Color(0xFFA9DCE5);

  static const Color textWarning = Color(0xFF8FC7D1);

  static const Color actionPrimary = Color(0xFF64ABB6);
  static const Color statusSuccess = Color(0xFFA5D2A2);
  static const Color statusWarning = Color(0xFF8FC7D1);

  static const Color brandGoogleRed = Color(0xFFEA4335);
  static const Color brandGoogleBlue = Color(0xFF4285F4);
  static const Color brandGoogleYellow = Color(0xFFFBBC05);
  static const Color brandGoogleGreen = Color(0xFF34A853);

  static const Color surfaceSuccessDeep = Color(0xFF284F2A);

  static const Color textSuccessSoft = Color(0xFF94C091);

  static const Color statusOffline = Color(0xFFB3261E);

  static const Color statusOnline = Color(0xFF1F7A3A);

  static const Color textOnStatus = Color(0xFFFFFFFF);

  static const Color radioFill = Color(0xFFFFFFFF);

  static const Color radioLine = Color(0xFF767676);

  static const Color textOnPrimary = backgroundPage;

  static const Color accentCyan = actionPrimary;

  static Color get surfaceTealTint => actionPrimary.withValues(alpha: 0.10);
  static Color get surfaceSuccessTint => statusSuccess.withValues(alpha: 0.10);
  static Color get surfaceWarningTint => statusWarning.withValues(alpha: 0.15);
  static Color get surfaceTransparent => backgroundPage.withValues(alpha: 0);
  static Color get overlayDimmed => backgroundPage.withValues(alpha: 0.60);
  static Color get effectTealGlow => actionPrimary.withValues(alpha: 0.20);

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
