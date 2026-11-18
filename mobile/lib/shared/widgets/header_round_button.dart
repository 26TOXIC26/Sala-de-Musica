import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import 'pressable_surface.dart';

class HeaderRoundButton extends StatelessWidget {
  const HeaderRoundButton({
    super.key,
    required this.onTap,
    required this.child,
  });

  static const double size = 36;

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: PressableSurface(
        onTap: onTap,
        shape: BoxShape.circle,
        hoverColor: AppColors.surfaceCard,
        hoverBorderColor: AppColors.actionPrimary.withValues(alpha: 0.4),
        pressedScale: 0.92,
        child: Center(child: child),
      ),
    );
  }
}
