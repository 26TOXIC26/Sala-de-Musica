import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/secondary_button.dart';
import '../../shared/widgets/status_pill.dart';
import 'profile_avatar.dart';

/// The first card of the Profile page: the big picture, the name, and the button
/// *Edit Profile*.
///
/// Figma: "Section - Profile Persona Card" (`1:1593`), 350 wide. The Figma card
/// also has the handle and the date of joining under the name, the *Premium
/// Member* label, and no gap for them here: the app has no data for them, so
/// they are not drawn and the button comes up. Figma also has a second button,
/// *Privacy Controls*, but it opened the same page as *Edit Profile* (the 3 privacy
/// layers are on the Edit page), so it is not drawn: one button, the whole width.
///
/// On a wide page the card can be much wider than on a phone: [buttonMaxWidth] then
/// keeps the button about as wide as on a phone, in the middle under the name.
class ProfilePersonaCard extends StatelessWidget {
  const ProfilePersonaCard({
    super.key,
    required this.name,
    this.image,
    this.premium = false,
    this.onEdit,
    this.buttonMaxWidth,
  });

  /// The name of the person.
  final String name;

  /// The picture of the person, or `null` for no picture.
  final ImageProvider? image;

  /// `true`: the label *Premium Member* of Figma is drawn under the name (bonus VI.3, the user is on
  /// the Premium offer). A Free user has no label: the card is as it was.
  final bool premium;

  /// What *Edit Profile* does. `null` makes the button pale.
  final VoidCallback? onEdit;

  /// The widest that *Edit Profile* gets, or `null`: the whole width of the card
  /// (Figma).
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
                  if (premium) ...[
                    const SizedBox(height: 6),
                    const Center(child: _PremiumLabel()),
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

/// *Premium Member*, the label that Figma draws under the name: a small round pill with the
/// sparkles, in the cyan of the app.
class _PremiumLabel extends StatelessWidget {
  const _PremiumLabel();

  @override
  Widget build(BuildContext context) {
    return StatusPill(
      text: 'Premium Member',
      background: AppColors.surfaceTealTint,
      color: AppColors.accentCyan,
      leading: const StatusPillIcon(
        'assets/icons/sparkles_22.svg',
        AppColors.accentCyan,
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
