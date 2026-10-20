import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';

/// A card: a box with the card color, round corners and a soft shadow.
///
/// Figma: the cards of the Settings page (`surface/card`, radius 12, padding
/// 16, shadow 0 4 12 at 15%).
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppShadows.card,
      ),
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }
}
