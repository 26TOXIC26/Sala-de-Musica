import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppShadows {
  AppShadows._();

  static const Color _black15 = Color(0x26000000);
  static const Color _black40 = Color(0x66000000);

  static const Color _black25 = Color(0x40000000);
  static const Color _black10 = Color(0x1A000000);

  static const Color _black65 = Color(0xA6000000);
  static const Color _black45 = Color(0x73000000);

  static const Color _black05 = Color(0x0D000000);

  static const Color _black50 = Color(0x80000000);

  static const Color _black04 = Color(0x0A000000);

  static double _radius(double figmaBlur) {
    final radius = (figmaBlur / 2 - 0.5) / 0.57735;
    return radius > 0 ? radius : 0.001;
  }

  static List<BoxShadow> get card => [
    BoxShadow(
      color: _black15,
      offset: const Offset(0, 4),
      blurRadius: _radius(12),
    ),
  ];

  static List<BoxShadow> get heroCard => [
    BoxShadow(
      color: _black25,
      offset: const Offset(0, 25),
      blurRadius: _radius(50),
      spreadRadius: -12,
    ),
  ];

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

  static List<BoxShadow> get primaryGlow => [
    BoxShadow(
      color: AppColors.effectTealGlow,
      offset: const Offset(0, 5),
      blurRadius: _radius(14),
    ),
  ];

  static List<BoxShadow> get subtle => [
    BoxShadow(
      color: _black05,
      offset: const Offset(0, 1),
      blurRadius: _radius(2),
    ),
  ];

  static List<BoxShadow> get avatarGlow => [
    BoxShadow(
      color: AppColors.actionPrimary.withValues(alpha: 0.25),
      offset: const Offset(0, 4),
      blurRadius: _radius(20),
    ),
  ];

  static List<BoxShadow> get premiumGlow => [
    BoxShadow(
      color: AppColors.actionPrimary.withValues(alpha: 0.55),
      blurRadius: _radius(24),
      spreadRadius: 1,
    ),
  ];

  static List<BoxShadow> get bottomBar => [
    BoxShadow(
      color: _black40,
      offset: const Offset(0, -4),
      blurRadius: _radius(20),
    ),
  ];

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

  static List<BoxShadow> get playButtonGlow => [
    BoxShadow(
      color: AppColors.actionPrimary.withValues(alpha: 0.25),
      offset: const Offset(0, 2),
      blurRadius: _radius(8),
    ),
  ];

  static List<BoxShadow> get createButtonGlow => [
    BoxShadow(
      color: AppColors.actionPrimary.withValues(alpha: 0.25),
      offset: const Offset(0, 2),
      blurRadius: _radius(4),
    ),
  ];

  static List<BoxShadow> get reviewHero => [
    BoxShadow(
      color: _black50,
      offset: const Offset(0, 4),
      blurRadius: _radius(20),
      spreadRadius: -2,
    ),
  ];

  static List<BoxShadow> get reviewBottomBar => [
    BoxShadow(
      color: _black40,
      offset: const Offset(0, -4),
      blurRadius: _radius(10),
    ),
  ];

  static List<BoxShadow> get launchButtonGlow => [
    BoxShadow(
      color: AppColors.actionPrimary.withValues(alpha: 0.35),
      offset: const Offset(0, 4),
      blurRadius: _radius(8),
    ),
  ];

  static List<BoxShadow> get liveHeader => [
    BoxShadow(
      color: _black04,
      offset: const Offset(0, 1),
      blurRadius: _radius(4),
    ),
  ];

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

  static List<BoxShadow> get coverCard => [
    BoxShadow(
      color: _black65,
      offset: const Offset(0, 12),
      blurRadius: _radius(32),
      spreadRadius: -4,
    ),
  ];

  static List<BoxShadow> get largePlayGlow => [
    BoxShadow(
      color: AppColors.actionPrimary.withValues(alpha: 0.35),
      offset: const Offset(0, 4),
      blurRadius: _radius(20),
    ),
  ];

  static List<BoxShadow> get scrubberGlow => [
    BoxShadow(
      color: AppColors.actionPrimary.withValues(alpha: 0.40),
      offset: const Offset(0, 2),
      blurRadius: _radius(8),
    ),
  ];

  static List<BoxShadow> get playerHeader => [
    BoxShadow(
      color: _black45,
      offset: const Offset(0, 4),
      blurRadius: _radius(16),
      spreadRadius: -2,
    ),
  ];

  static List<BoxShadow> get addTrackGlow => [
    BoxShadow(
      color: AppColors.actionPrimary.withValues(alpha: 0.30),
      offset: const Offset(0, 4),
      blurRadius: _radius(8),
    ),
  ];

  static List<BoxShadow> get collaboratorFace => [
    const BoxShadow(color: AppColors.surfaceCard, spreadRadius: 1),
    BoxShadow(
      color: _black05,
      offset: const Offset(0, 1),
      blurRadius: _radius(2),
    ),
  ];

  static List<BoxShadow> get collaboratorMore => [
    const BoxShadow(color: AppColors.surfaceCard, spreadRadius: 1),
  ];

  static List<BoxShadow> get faceRing => [
    const BoxShadow(color: AppColors.backgroundPage, spreadRadius: 2),
  ];

  static List<BoxShadow> get buttonLift => [
    BoxShadow(
      color: _black05,
      offset: const Offset(0, 1),
      blurRadius: _radius(1),
    ),
  ];

  static List<BoxShadow> ring(Color color) => [
    BoxShadow(color: color, spreadRadius: 2),
  ];

  static List<BoxShadow> get quickActionGlow => [
    BoxShadow(
      color: AppColors.effectTealGlow,
      offset: const Offset(0, 2),
      blurRadius: _radius(3),
    ),
  ];

  static List<BoxShadow> dotHalo(Color color) => [
    BoxShadow(color: color.withValues(alpha: 0.3), spreadRadius: 3),
  ];
}
