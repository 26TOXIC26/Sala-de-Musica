import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import 'pressable_surface.dart';

/// A round button of the top of a page (the theme, the notifications, the profile): 36
/// pixels, the chip color with a thin line, and a soft answer to the mouse and the finger
/// ([PressableSurface]). The three buttons of [HeaderActions] are this one, so they have the
/// same size and the same look.
///
/// The caller gives the `Semantics` (the name of the button) and the [child] (an icon of 18,
/// or the picture of the user, which is [size] minus the 2 pixels of the line).
class HeaderRoundButton extends StatelessWidget {
  const HeaderRoundButton({
    super.key,
    required this.onTap,
    required this.child,
  });

  /// The width and the height.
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
