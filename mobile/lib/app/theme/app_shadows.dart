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

  /// Black at 25% and at 10%: the shadows of the Welcome page.
  static const Color _black25 = Color(0x40000000);
  static const Color _black10 = Color(0x1A000000);

  /// Black at 5%: the light shadow of the small buttons of the Profile page.
  static const Color _black05 = Color(0x0D000000);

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

  /// The big picture card of the Welcome page. Figma: `0 25 50` with a spread
  /// of -12, at 25% black. (A negative spread makes the shadow smaller than the
  /// card, so it only shows under it.)
  static List<BoxShadow> get heroCard => [
    BoxShadow(
      color: _black25,
      offset: const Offset(0, 25),
      blurRadius: _radius(50),
      spreadRadius: -12,
    ),
  ];

  /// A small thing that floats over a picture (the pills and the logo tile of
  /// the Welcome page), and the cards of the Profile page. Figma: two shadows,
  /// `0 2 4` with a spread of -2 and `0 4 6` with a spread of -1, both at 10%
  /// black.
  static List<BoxShadow> get floating => [
    BoxShadow(
      color: _black10,
      offset: const Offset(0, 2),
      blurRadius: _radius(4),
      spreadRadius: -2,
    ),
    BoxShadow(
      color: _black10,
      offset: const Offset(0, 4),
      blurRadius: _radius(6),
      spreadRadius: -1,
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

  /// A very light shadow under a small control (the round buttons and the buttons
  /// of the cards of the Profile page). Figma: `0 1 2` at 5% black.
  static List<BoxShadow> get subtle => [
    BoxShadow(
      color: _black05,
      offset: const Offset(0, 1),
      blurRadius: _radius(2),
    ),
  ];

  /// The glow under the big picture of the Profile page. Figma: `0 4 20` in the
  /// main cyan at 25%.
  static List<BoxShadow> get avatarGlow => [
    BoxShadow(
      color: AppColors.actionPrimary.withValues(alpha: 0.25),
      offset: const Offset(0, 4),
      blurRadius: _radius(20),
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

  /// The card of the mini player. Figma: two shadows, `0 4 6` with a spread of -4
  /// and `0 10 15` with a spread of -3, both at 10% black.
  static List<BoxShadow> get miniPlayer => [
    BoxShadow(
      color: _black10,
      offset: const Offset(0, 4),
      blurRadius: _radius(6),
      spreadRadius: -4,
    ),
    BoxShadow(
      color: _black10,
      offset: const Offset(0, 10),
      blurRadius: _radius(15),
      spreadRadius: -3,
    ),
  ];

  /// The glow under the round play button of the mini player. Figma: `0 2 8` in
  /// the main cyan at 25%.
  static List<BoxShadow> get playButtonGlow => [
    BoxShadow(
      color: AppColors.actionPrimary.withValues(alpha: 0.25),
      offset: const Offset(0, 2),
      blurRadius: _radius(8),
    ),
  ];
}
