import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import 'status_pill.dart';

class PremiumBadge extends StatelessWidget {
  const PremiumBadge({super.key});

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
