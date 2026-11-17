import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/premium_ring.dart';

/// The big picture of the Profile page: a round picture of 88 pixels inside a
/// ring of 4 pixels with a gradient (cyan, then grey, then light cyan) and a
/// soft cyan glow under it, and a green check at the bottom right.
///
/// Figma: the avatar of "Section - Profile Persona Card" (96 x 96).
///
/// The check says that the email of the user is verified. A user who is logged
/// in always has a verified email (the backend lets nobody else in), so it is
/// always there.
///
/// **A Premium account** (bonus VI.3, [premium]) has a ring of the primary color, the same on every
/// side, with a stronger halo ([PremiumRing]), instead of the gradient of Figma. The size does not
/// change: it is 96 in both cases.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, this.image, this.premium = false});

  /// The picture. `null` means: no picture (a person on a dark disc).
  final ImageProvider? image;

  /// `true` for an account on the Premium offer: the ring of the primary color.
  final bool premium;

  @override
  Widget build(BuildContext context) {
    final picture = AppAvatar(size: 88, image: image);
    return SizedBox(
      width: 96,
      height: 96,
      child: Stack(
        // The check goes 2 pixels out of the 96.
        clipBehavior: Clip.none,
        children: [
          if (premium)
            PremiumRing(width: 4, child: picture)
          else
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                // Figma: from the bottom left to the top right.
                gradient: const LinearGradient(
                  begin: Alignment.bottomLeft,
                  end: Alignment.topRight,
                  colors: [
                    AppColors.actionPrimary,
                    AppColors.surfaceRaised,
                    // The same light cyan as `status/warning` (Figma uses it for
                    // the end of this ring).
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

/// A green disc with a check, inside a dark ring of 2 pixels: 28 pixels in all.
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
            // The ring has the color of the page.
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

/// The check inside the green disc (7.5 x 5.7, already dark green in its file).
class _CheckMark extends StatelessWidget {
  const _CheckMark();

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset('assets/icons/check_small.svg');
  }
}
