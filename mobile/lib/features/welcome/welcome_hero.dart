import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';

/// The big picture card at the top of the Welcome page.
///
/// Figma: "Atmospheric Editorial Background Card" (`1:2497`): 350 x 320, corners
/// of 16, a picture that fills it, a dark veil that is stronger at the bottom,
/// and 3 things on top of the picture: a small pill at the top left (*Brooklyn
/// Sound Node · 12 active*), a pill with 3 faces at the top right, and the logo
/// of the app with its name at the bottom left.
///
/// The picture and the numbers are in the design only to show the mood: nothing
/// here comes from the backend.
class WelcomeHero extends StatelessWidget {
  const WelcomeHero({super.key});

  /// The height of the card in Figma. The width is the width of the page.
  static const double height = 320;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      // Only the shadow, and no fill under the picture: the picture covers the
      // card, and a fill would show as a thin light line at the soft edge of the
      // round corners (the bottom of the picture is as dark as the page).
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppShadows.heroCard,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: height,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // The picture fills the card and is cut at its edges, in the
              // middle (Figma: "crop").
              Image.asset(
                'assets/images/welcome_hero.jpg',
                fit: BoxFit.cover,
                // A picture for the mood: a screen reader skips it.
                excludeFromSemantics: true,
              ),
              // The veil: the color of the page, 30% at the top, 75% in the
              // middle and 100% at the bottom, so the name of the app is easy
              // to read.
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      AppColors.backgroundPage,
                      AppColors.backgroundPage.withValues(alpha: 0.75),
                      AppColors.backgroundPage.withValues(alpha: 0.30),
                    ],
                    stops: const [0, 0.5, 1],
                  ),
                ),
              ),
              const Positioned(left: 16, top: 16, child: _ProximityBadge()),
              const Positioned(right: 16, top: 16, child: _ListenerStack()),
              // Figma: the lockup is 46 pixels high, 26 above the bottom edge.
              const Positioned(left: 16, bottom: 26, child: _BrandLockup()),
            ],
          ),
        ),
      ),
    );
  }
}

/// A pill of frosted glass: the picture behind it is blurred, and a dark color
/// is on top.
///
/// Figma: a fill with some transparency and a *background blur* of 12 (a sigma
/// of 6, see `AppShadows`).
class _GlassPill extends StatelessWidget {
  const _GlassPill({
    required this.color,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.shadows = const [],
  });

  final Color color;
  final Widget child;
  final EdgeInsets padding;
  final List<BoxShadow> shadows;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        boxShadow: shadows,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
          child: ColoredBox(
            color: color,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

/// *● Brooklyn Sound Node · 12 active*: a green dot, a place, and how many
/// people listen there. Figma: 28 pixels high, 216 wide.
class _ProximityBadge extends StatelessWidget {
  const _ProximityBadge();

  @override
  Widget build(BuildContext context) {
    // Figma: Inter Medium 12, tracking -0.3, a line of 16.
    final text = AppText.body12Medium.copyWith(
      letterSpacing: -0.3,
      height: 16 / 12,
    );

    return _GlassPill(
      color: AppColors.surfaceCard.withValues(alpha: 0.9),
      shadows: AppShadows.floating,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.statusSuccess,
            ),
            child: const SizedBox(width: 8, height: 8),
          ),
          const SizedBox(width: 8),
          Text.rich(
            TextSpan(
              style: text,
              children: [
                const TextSpan(text: 'Brooklyn Sound Node · '),
                TextSpan(
                  text: '12 active',
                  style: text.copyWith(color: AppColors.statusSuccess),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 3 round faces that overlap by 8 pixels, in a pill. Figma: 64 x 32, the faces
/// are 24 pixels, 4 pixels from the edge.
class _ListenerStack extends StatelessWidget {
  const _ListenerStack();

  static const _faces = [
    'assets/images/listener_1.jpg',
    'assets/images/listener_2.jpg',
    'assets/images/listener_3.jpg',
  ];

  @override
  Widget build(BuildContext context) {
    return _GlassPill(
      color: AppColors.surfaceCard.withValues(alpha: 0.8),
      padding: const EdgeInsets.all(4),
      child: SizedBox(
        // 3 faces of 24, each 16 pixels after the one before.
        width: 56,
        height: 24,
        child: Stack(
          children: [
            // A face over the one before it, like Figma draws them.
            for (var i = 0; i < _faces.length; i++)
              Positioned(
                left: i * 16.0,
                child: ClipOval(
                  child: ColoredBox(
                    color: AppColors.surfaceChip,
                    child: Image.asset(
                      _faces[i],
                      width: 24,
                      height: 24,
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The logo tile, the name *Music Room* with a green dot, and *Session Hub
/// v2.4* under it. Figma: "Brand Identity Centerpiece over scrim".
class _BrandLockup extends StatelessWidget {
  const _BrandLockup();

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Figma: the lockup is 46 pixels high, with 2.5 pixels under the texts.
      padding: const EdgeInsets.only(bottom: 2.5),
      child: _lockup(),
    );
  }

  Widget _lockup() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Figma: the tile is 3 pixels under the top of the lockup.
        const Padding(padding: EdgeInsets.only(top: 3), child: _LogoTile()),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Music Room',
                  // Figma: Plus Jakarta Sans Bold 18, tracking -0.45, a line of
                  // 24 (a raw style of the frame, not a named one).
                  style: AppText.title18.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.45,
                    height: 24 / 18,
                  ),
                ),
                const SizedBox(width: 6),
                DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.statusSuccess,
                  ),
                  child: const SizedBox(width: 6, height: 6),
                ),
              ],
            ),
            const SizedBox(height: 3.5),
            Text(
              'Session Hub v2.4',
              // Figma: Inter Medium 12, tracking 0.24, a line of 16.
              style: AppText.body12Medium.copyWith(
                color: AppColors.textSoft,
                letterSpacing: 0.24,
                height: 16 / 12,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The logo of the app: a dark rounded square with the broadcast sign, and a
/// small green dot ("online") on its bottom right corner. Figma: 40 pixels,
/// corners of 12; the dot is 10 pixels with a ring of 2 pixels in the color of
/// the page.
class _LogoTile extends StatelessWidget {
  const _LogoTile();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 40,
      height: 40,
      child: Stack(
        // The dot and its ring go 2 pixels outside of the tile.
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.surfaceRaised,
                borderRadius: BorderRadius.circular(12),
                boxShadow: AppShadows.floating,
              ),
              child: Center(
                child: SvgPicture.asset(
                  'assets/icons/radio_logo.svg',
                  width: 24,
                  height: 24,
                ),
              ),
            ),
          ),
          Positioned(
            left: 30,
            top: 30,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.backgroundPage,
              ),
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.statusSuccess,
                  ),
                  child: const SizedBox(width: 10, height: 10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
