import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';

class PremiumRing extends StatelessWidget {
  const PremiumRing({
    super.key,
    required this.width,
    required this.child,
    this.glow = true,
  });

  final double width;

  final Widget child;

  final bool glow;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.actionPrimary,
        boxShadow: glow ? AppShadows.premiumGlow : null,
      ),
      child: Padding(padding: EdgeInsets.all(width), child: child),
    );
  }
}
