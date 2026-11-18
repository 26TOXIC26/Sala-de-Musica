import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import 'app_image.dart';
import 'premium_ring.dart';

class AppAvatar extends StatelessWidget {
  const AppAvatar({
    super.key,
    required this.size,
    this.image,
    this.premium = false,
  });

  final double size;

  final ImageProvider? image;

  final bool premium;

  static double premiumRingWidth(double size) {
    if (size < 20) return 1;
    if (size < 32) return 1.5;
    return 2;
  }

  @override
  Widget build(BuildContext context) {
    final ring = premium ? premiumRingWidth(size) : 0.0;
    final inner = size - 2 * ring;
    Widget picture;
    if (image == null) {
      picture = _NoPicture(size: inner);
    } else {
      picture = AppImage(
        image: image!,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _NoPicture(size: inner),
      );
    }

    if (!premium) {
      return SizedBox(
        width: size,
        height: size,
        child: ClipOval(child: picture),
      );
    }
    return SizedBox(
      width: size,
      height: size,
      child: PremiumRing(
        width: ring,
        glow: false,
        child: SizedBox(
          width: inner,
          height: inner,
          child: ClipOval(child: picture),
        ),
      ),
    );
  }
}

class _NoPicture extends StatelessWidget {
  const _NoPicture({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.surfaceRaised,
      child: Center(
        child: SvgPicture.asset(
          'assets/icons/user_round.svg',
          width: size / 2,
          height: size / 2,
          colorFilter: const ColorFilter.mode(
            AppColors.textSoft,
            BlendMode.srcIn,
          ),
        ),
      ),
    );
  }
}

ImageProvider? avatarImage(String? url) {
  return url == null || url.isEmpty ? null : NetworkImage(url);
}
