import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import 'status_pill.dart';

/// The badge *Premium account* of the profile of a user who is on the Premium offer (bonus VI.3): a
/// small round pill, filled with the primary color of the app (like the big buttons), with the
/// sparkles of Figma's *Premium Member* label.
///
/// It is under the name on the Profile tab (the user's own) and on the page of another person, next
/// to the ring of the picture ([PremiumRing]). Only a Premium account has it.
class PremiumBadge extends StatelessWidget {
  const PremiumBadge({super.key});

  /// The words of the badge.
  static const String text = 'Premium account';

  @override
  Widget build(BuildContext context) {
    return const StatusPill(
      text: text,
      background: AppColors.actionPrimary,
      color: AppColors.textOnPrimary,
      leading: StatusPillIcon(
        'assets/icons/sparkles_22.svg',
        AppColors.textOnPrimary,
      ),
    );
  }
}
