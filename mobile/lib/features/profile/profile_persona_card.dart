import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/premium_badge.dart';
import '../../shared/widgets/secondary_button.dart';
import 'profile_avatar.dart';

class ProfilePersonaCard extends StatelessWidget {
  const ProfilePersonaCard({
    super.key,
    required this.name,
    this.image,
    this.premium = false,
    this.onEdit,
    this.buttonMaxWidth,
  });

  final String name;

  final ImageProvider? image;

  final bool premium;

  final VoidCallback? onEdit;

  final double? buttonMaxWidth;

  @override
  Widget build(BuildContext context) {
    final edit = SecondaryButton(
      kind: SecondaryButtonKind.compact,
      label: 'Edit Profile',
      iconAsset: 'assets/icons/pencil.svg',
      letterSpacing: 0.14,
      onPressed: onEdit,
    );
    final maxWidth = buttonMaxWidth;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceChip,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: AppShadows.floating,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          children: [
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
                  Center(
                    child: ProfileAvatar(image: image, premium: premium),
                  ),
                  const SizedBox(height: 8),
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
                  if (premium) ...[
                    const SizedBox(height: 6),
                    const Center(child: PremiumBadge()),
                  ],
                  const SizedBox(height: 16),
                  if (maxWidth == null)
                    edit
                  else
                    Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: maxWidth),
                        child: edit,
                      ),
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

class _Glow extends StatelessWidget {
  const _Glow();

  @override
  Widget build(BuildContext context) {
    return ImageFiltered(
      imageFilter: ImageFilter.blur(
        sigmaX: 20,
        sigmaY: 20,
        tileMode: TileMode.decal,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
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
