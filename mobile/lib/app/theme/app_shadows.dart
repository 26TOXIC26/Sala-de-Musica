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

  /// Black at 65% and at 45%: the shadows of the cover and of the header of the
  /// Now Playing page.
  static const Color _black65 = Color(0xA6000000);
  static const Color _black45 = Color(0x73000000);

  /// Black at 5%: the light shadow of the small buttons of the Profile page.
  static const Color _black05 = Color(0x0D000000);

  /// Black at 50%: the big card of the review page.
  static const Color _black50 = Color(0x80000000);

  /// Black at 4%: the shadow under the header of the live room.
  static const Color _black04 = Color(0x0A000000);

  /// Turns the blur of Figma into the `blurRadius` of Flutter. A blur of 1 gives 0, and
  /// Flutter draws a radius of 0 with no blur at all: a tiny radius keeps its half pixel.
  static double _radius(double figmaBlur) {
    final radius = (figmaBlur / 2 - 0.5) / 0.57735;
    return radius > 0 ? radius : 0.001;
  }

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

  /// The halo around the picture of a Premium account (bonus VI.3): the same cyan as its ring, stronger
  /// than [avatarGlow] and the same on every side, so the ring seems lit. Not in Figma: it was asked
  /// for, so that anybody can see that the Premium offer works.
  static List<BoxShadow> get premiumGlow => [
    BoxShadow(
      color: AppColors.actionPrimary.withValues(alpha: 0.55),
      blurRadius: _radius(24),
      spreadRadius: 1,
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

  /// The glow under the big button of the Create Room page. Figma: `0 2 4` in the
  /// main cyan at 25%.
  static List<BoxShadow> get createButtonGlow => [
    BoxShadow(
      color: AppColors.actionPrimary.withValues(alpha: 0.25),
      offset: const Offset(0, 2),
      blurRadius: _radius(4),
    ),
  ];

  /// The first card of the review page (Create Room, step 2). Figma: `0 4 20` with a
  /// spread of -2, at 50% black. (The other cards of the page use [playerHeader].)
  static List<BoxShadow> get reviewHero => [
    BoxShadow(
      color: _black50,
      offset: const Offset(0, 4),
      blurRadius: _radius(20),
      spreadRadius: -2,
    ),
  ];

  /// The shadow above the bottom bar of the review page. Figma: `0 -4 10` at 40%
  /// black.
  static List<BoxShadow> get reviewBottomBar => [
    BoxShadow(
      color: _black40,
      offset: const Offset(0, -4),
      blurRadius: _radius(10),
    ),
  ];

  /// The glow under the button *Launch Room* of the review page. Figma: `0 4 8` in the
  /// main cyan at 35%.
  static List<BoxShadow> get launchButtonGlow => [
    BoxShadow(
      color: AppColors.actionPrimary.withValues(alpha: 0.35),
      offset: const Offset(0, 4),
      blurRadius: _radius(8),
    ),
  ];

  /// The shadow under the header of the live room page. Figma: `0 1 4` at 4% black.
  static List<BoxShadow> get liveHeader => [
    BoxShadow(
      color: _black04,
      offset: const Offset(0, 1),
      blurRadius: _radius(4),
    ),
  ];

  /// The cover in the card of the live room. Figma: two shadows, `0 20 25` with a
  /// spread of -5 and `0 8 10` with a spread of -6, both at 10% black.
  static List<BoxShadow> get liveCover => [
    BoxShadow(
      color: _black10,
      offset: const Offset(0, 20),
      blurRadius: _radius(25),
      spreadRadius: -5,
    ),
    BoxShadow(
      color: _black10,
      offset: const Offset(0, 8),
      blurRadius: _radius(10),
      spreadRadius: -6,
    ),
  ];

  /// The frame of the big cover of the Now Playing page. Figma: `0 12 32` with a
  /// spread of -4, at 65% black.
  static List<BoxShadow> get coverCard => [
    BoxShadow(
      color: _black65,
      offset: const Offset(0, 12),
      blurRadius: _radius(32),
      spreadRadius: -4,
    ),
  ];

  /// The glow under the big round play button of the Now Playing page. Figma: `0 4
  /// 20` in the main cyan at 35%.
  static List<BoxShadow> get largePlayGlow => [
    BoxShadow(
      color: AppColors.actionPrimary.withValues(alpha: 0.35),
      offset: const Offset(0, 4),
      blurRadius: _radius(20),
    ),
  ];

  /// The glow under the round handle of the progress line. Figma: `0 2 8` in the
  /// main cyan at 40%.
  static List<BoxShadow> get scrubberGlow => [
    BoxShadow(
      color: AppColors.actionPrimary.withValues(alpha: 0.40),
      offset: const Offset(0, 2),
      blurRadius: _radius(8),
    ),
  ];

  /// The shadow under the header of the Now Playing page. Figma: `0 4 16` with a
  /// spread of -2, at 45% black.
  static List<BoxShadow> get playerHeader => [
    BoxShadow(
      color: _black45,
      offset: const Offset(0, 4),
      blurRadius: _radius(16),
      spreadRadius: -2,
    ),
  ];

  /// The glow under the floating cyan button of the editor (*Add Track*). Figma: `0 4 8`
  /// in the main cyan at 30%.
  static List<BoxShadow> get addTrackGlow => [
    BoxShadow(
      color: AppColors.actionPrimary.withValues(alpha: 0.30),
      offset: const Offset(0, 4),
      blurRadius: _radius(8),
    ),
  ];

  /// The ring of 1 pixel in the card color around a small face of the stack of
  /// collaborators, and a very light shadow under it. Figma: `0 0 0` with a spread of 1,
  /// and `0 1 2` at 5% black.
  static List<BoxShadow> get collaboratorFace => [
    const BoxShadow(color: AppColors.surfaceCard, spreadRadius: 1),
    BoxShadow(
      color: _black05,
      offset: const Offset(0, 1),
      blurRadius: _radius(2),
    ),
  ];

  /// The ring of the last bubble of the stack (*+2*): the ring only, with no shadow.
  static List<BoxShadow> get collaboratorMore => [
    const BoxShadow(color: AppColors.surfaceCard, spreadRadius: 1),
  ];

  /// The ring of 2 pixels in the page color around a small round face, so the faces
  /// that overlap are cut apart. Figma: a shadow `0 0 0` with a spread of 2.
  static List<BoxShadow> get faceRing => [
    const BoxShadow(color: AppColors.backgroundPage, spreadRadius: 2),
  ];

  /// The light lift of a small button or a small round badge (*Revoke* and the shield
  /// of the devices page). Figma: a drop shadow `0 1 1` in black at 5%.
  static List<BoxShadow> get buttonLift => [
    BoxShadow(
      color: _black05,
      offset: const Offset(0, 1),
      blurRadius: _radius(1),
    ),
  ];

  /// A ring of 2 pixels in [color] (the color of the card under it) around a small
  /// round sign, so the sign is cut out of what it covers. Figma: a shadow `0 0 0`
  /// with a spread of 2 (the signs on the icons of the devices page).
  static List<BoxShadow> ring(Color color) => [
    BoxShadow(color: color, spreadRadius: 2),
  ];

  /// The glow under the cyan round of *Create Room* on the Home page. Figma: `0 2 3` in
  /// `effect/teal-glow` (the main cyan at 20%).
  static List<BoxShadow> get quickActionGlow => [
    BoxShadow(
      color: AppColors.effectTealGlow,
      offset: const Offset(0, 2),
      blurRadius: _radius(3),
    ),
  ];

  /// The soft ring round a small status dot (the green dot of *Synced*): the same color at
  /// 30%, 3 pixels wide, with no blur. It takes no room (a shadow is not part of the layout).
  static List<BoxShadow> dotHalo(Color color) => [
    BoxShadow(color: color.withValues(alpha: 0.3), spreadRadius: 3),
  ];
}
