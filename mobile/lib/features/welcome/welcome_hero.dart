import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_image.dart';
import '../../shared/widgets/logo_mark.dart';

class WelcomeHero extends StatelessWidget {
  const WelcomeHero({super.key, this.height = phoneHeight});

  static const double phoneHeight = 320;

  static const double facesMinWidth = 16 + 216 + 8 + 64 + 16;

  static const double placeMinWidth = 16 + 216 + 16;

  static const double _placeTextWidth = 216 - 2 * 12 - 8 - 8;

  final double? height;

  double _placeGrowth(BuildContext context) {
    final fontSize = AppText.body12Medium.fontSize!;
    final scale = MediaQuery.textScalerOf(context).scale(fontSize) / fontSize;
    return (scale - 1) * _placeTextWidth;
  }

  @override
  Widget build(BuildContext context) {
    final growth = _placeGrowth(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppShadows.heroCard,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: height,
          child: LayoutBuilder(
            builder: (context, card) {
              return Stack(
                fit: StackFit.expand,
                children: [
                  const AppImage(
                    image: AssetImage('assets/images/welcome_hero.jpg'),
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                  ),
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
                  if (card.maxWidth >= placeMinWidth + growth)
                    const Positioned(
                      left: 16,
                      top: 16,
                      child: _ProximityBadge(),
                    ),
                  if (card.maxWidth >= facesMinWidth + growth)
                    const Positioned(
                      right: 16,
                      top: 16,
                      child: _ListenerStack(),
                    ),
                  const Positioned(left: 16, bottom: 26, child: _BrandLockup()),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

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

class _ProximityBadge extends StatelessWidget {
  const _ProximityBadge();

  @override
  Widget build(BuildContext context) {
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
        width: 56,
        height: 24,
        child: Stack(
          children: [
            for (var i = 0; i < _faces.length; i++)
              Positioned(
                left: i * 16.0,
                child: ClipOval(
                  child: ColoredBox(
                    color: AppColors.surfaceChip,
                    child: AppImage(
                      image: AssetImage(_faces[i]),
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

class _BrandLockup extends StatelessWidget {
  const _BrandLockup();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2.5),
      child: _lockup(),
    );
  }

  Widget _lockup() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(padding: EdgeInsets.only(top: 3), child: _LogoTile()),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Sala de Musica',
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

class _LogoTile extends StatelessWidget {
  const _LogoTile();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 40,
      height: 40,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                boxShadow: AppShadows.floating,
              ),
              child: const LogoMark(size: 40, radius: 12),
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
