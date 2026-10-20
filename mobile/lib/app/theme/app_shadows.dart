import 'package:flutter/material.dart';

import 'app_colors.dart';

/// The shadows of the design.
///
/// Figma writes a shadow as "x, y, blur, color", for example `0 4 12` at 15%
/// black. Figma blurs like a web page does: its blur number is two times the
/// width of the Gaussian blur (the "sigma"). Flutter's `blurRadius` is not the
/// same number: Flutter makes `sigma = 0.57735 * blurRadius + 0.5`. So we can
/// not copy the Figma number. [_radius] turns it into the number that Flutter
/// needs (a Figma blur of 12 is about 9.5 in Flutter, and 20 is about 16.5).
///
/// Rule: like a color, never write a shadow inside a screen. Use a name from
/// this class.
class AppShadows {
  // This class only holds shadows, so nobody should make an object of it.
  AppShadows._();

  /// Black at 15% and black at 40%, as in Figma. (A shadow has no color
  /// variable in Figma, so these two are not in `AppColors`.)
  static const Color _black15 = Color(0x26000000);
  static const Color _black40 = Color(0x66000000);

  /// Turns the blur of Figma into the `blurRadius` of Flutter.
  static double _radius(double figmaBlur) => (figmaBlur / 2 - 0.5) / 0.57735;

  /// The shadow of a card. Figma: `0 4 12` at 15% black (the cards of the
  /// Settings page).
  static List<BoxShadow> get card => [
    BoxShadow(
      color: _black15,
      offset: const Offset(0, 4),
      blurRadius: _radius(12),
    ),
  ];

  /// The glow under a large primary button. Figma: `0 5 14` in the color
  /// `effect/teal-glow` (the main cyan at 20%). It is a getter because that
  /// color is made with an opacity.
  static List<BoxShadow> get primaryGlow => [
    BoxShadow(
      color: AppColors.effectTealGlow,
      offset: const Offset(0, 5),
      blurRadius: _radius(14),
    ),
  ];

  /// The shadow above the bottom bar. Figma: `0 -4 20` at 40% black.
  static List<BoxShadow> get bottomBar => [
    BoxShadow(
      color: _black40,
      offset: const Offset(0, -4),
      blurRadius: _radius(20),
    ),
  ];
}
