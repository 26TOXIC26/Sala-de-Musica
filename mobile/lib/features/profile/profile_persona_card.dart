import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/secondary_button.dart';
import 'profile_avatar.dart';

/// The first card of the Profile page: the big picture, the name, and the two
/// buttons *Edit Profile* and *Privacy Controls*.
///
/// Figma: "Section - Profile Persona Card" (`1:1593`), 350 wide. The Figma card
/// also has the handle and the date of joining under the name, the *Premium
/// Member* label, and no gap for them here: the app has no data for them, so
/// they are not drawn and the buttons come up.
class ProfilePersonaCard extends StatelessWidget {
  const ProfilePersonaCard({
    super.key,
    required this.name,
    this.image,
    this.onEdit,
    this.onPrivacy,
  });

  /// The name of the person.
  final String name;

  /// The picture of the person, or `null` for no picture.
  final ImageProvider? image;

  /// What *Edit Profile* does. `null` makes the button pale.
  final VoidCallback? onEdit;

  /// What *Privacy Controls* does. `null` makes the button pale.
  final VoidCallback? onPrivacy;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceChip,
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppShadows.floating,
      ),
      // The glow goes out of the corner: the round corners cut it.
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          children: [
            // Figma: a circle of 176 pixels, 48 pixels out of the top and the
            // right, with a soft gradient and a blur of 40 (a sigma of 20).
            const Positioned(
              top: -48,
              right: -48,
              width: 176,
              height: 176,
              child: _Glow(),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(child: ProfileAvatar(image: image)),
                  // Figma: 8 pixels of space under the picture.
                  const SizedBox(height: 8),
                  // Figma: Plus Jakarta Sans SemiBold 22 — 30, tracking -0.22.
                  Text(
                    name,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.title22.copyWith(
                      height: 30 / 22,
                      letterSpacing: -0.22,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: SecondaryButton(
                          kind: SecondaryButtonKind.compact,
                          label: 'Edit Profile',
                          iconAsset: 'assets/icons/pencil.svg',
                          letterSpacing: 0.14,
                          onPressed: onEdit,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: SecondaryButton(
                          kind: SecondaryButtonKind.compact,
                          label: 'Privacy Controls',
                          iconAsset: 'assets/icons/shield.svg',
                          // Figma: the shield is cyan, the pencil is not.
                          iconColor: AppColors.accentCyan,
                          letterSpacing: 0.14,
                          onPressed: onPrivacy,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The soft light in the top right corner of the card.
class _Glow extends StatelessWidget {
  const _Glow();

  @override
  Widget build(BuildContext context) {
    return ImageFiltered(
      // `decal`: nothing is drawn outside the circle, so the edge fades away.
      imageFilter: ImageFilter.blur(
        sigmaX: 20,
        sigmaY: 20,
        tileMode: TileMode.decal,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          // Figma: from the top left to the bottom right, cyan at 15%, then
          // light cyan at 10%, then nothing.
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.actionPrimary.withValues(alpha: 0.15),
              AppColors.statusWarning.withValues(alpha: 0.10),
              AppColors.statusWarning.withValues(alpha: 0),
            ],
            stops: const [0, 0.5, 1],
          ),
        ),
      ),
    );
  }
}
