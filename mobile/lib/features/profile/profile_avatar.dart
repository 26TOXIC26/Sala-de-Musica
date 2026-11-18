import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/premium_ring.dart';

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, this.image, this.premium = false});

  final ImageProvider? image;

  final bool premium;

  @override
  Widget build(BuildContext context) {
    final picture = AppAvatar(size: 88, image: image);
    return SizedBox(
      width: 96,
      height: 96,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (premium)
            PremiumRing(width: 4, child: picture)
          else
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.bottomLeft,
                  end: Alignment.topRight,
                  colors: [
                    AppColors.actionPrimary,
                    AppColors.surfaceRaised,
                    AppColors.statusWarning,
                  ],
                  stops: [0, 0.5, 1],
                ),
                boxShadow: AppShadows.avatarGlow,
              ),
              child: Padding(padding: const EdgeInsets.all(4), child: picture),
            ),
          const Positioned(left: 70, top: 70, child: _VerifiedCheck()),
        ],
      ),
    );
  }
}

class _VerifiedCheck extends StatelessWidget {
  const _VerifiedCheck();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Email verified',
      child: const SizedBox(
        width: 28,
        height: 28,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.backgroundPage,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: SizedBox(
              width: 14,
              height: 14,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.statusSuccess,
                  shape: BoxShape.circle,
                ),
                child: Center(child: _CheckMark()),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckMark extends StatelessWidget {
  const _CheckMark();

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset('assets/icons/check_small.svg');
  }
}
