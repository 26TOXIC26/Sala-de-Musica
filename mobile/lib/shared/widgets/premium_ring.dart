import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';

/// The ring of the primary color around the round picture of a **Premium account** (bonus VI.3,
/// *Free subscription vs. Paid subscription*), with a soft halo of the same color: it is what lets
/// anybody see, at a glance, that an account is on the Premium offer. A Free account has no ring of
/// this kind.
///
/// ```dart
/// PremiumRing(width: 4, child: AppAvatar(size: 88, image: image)) // 96 in all
/// ```
///
/// The ring is drawn **outside** the picture: the size of the widget is the size of the [child] plus
/// two times [width]. The caller makes the picture that much smaller where the room is fixed (the
/// 36 pixels of the button of the top of a page).
class PremiumRing extends StatelessWidget {
  const PremiumRing({
    super.key,
    required this.width,
    required this.child,
    this.glow = true,
  });

  /// How thick the ring is, in pixels.
  final double width;

  /// The picture inside the ring (a round [AppAvatar]).
  final Widget child;

  /// `true`: the halo around the ring ([AppShadows.premiumGlow]). A small picture, like the one of
  /// the top of a page, goes without it.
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
