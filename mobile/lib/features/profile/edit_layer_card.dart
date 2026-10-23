import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';

/// One of the 3 cards of the Edit profile page (*Public information*,
/// *Friends-only circle*, *Private vault*): a card with a heading (an icon, the
/// pill that says who can read it, and the title), and the parts under it, 16
/// pixels apart.
///
/// Figma: the 3 frames of the Edit profile page (`17:48919`, `17:48959`,
/// `17:48972`): 350 wide, the card color, 16 inside, round corners of 12 and the
/// shadow of the cards. They look like the cards of the Profile page, but they
/// are a design of their own (`ProfileLayerCard` is the one of the Profile page).
class EditLayerCard extends StatelessWidget {
  const EditLayerCard({
    super.key,
    required this.iconAsset,
    required this.iconColor,
    required this.pill,
    required this.title,
    required this.children,
  });

  /// The SVG file of the icon at the top left (20 x 20).
  final String iconAsset;

  /// The color of the icon.
  final Color iconColor;

  /// The pill at the top right (a `StatusPill`: *Everyone*, *Friends only*,
  /// *Only you*).
  final Widget pill;

  /// The name of the layer.
  final String title;

  /// What is under the heading.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppShadows.card,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The icon and the pill, 26 high.
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                SvgPicture.asset(
                  iconAsset,
                  width: 20,
                  height: 20,
                  colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
                ),
                pill,
              ],
            ),
            const SizedBox(height: 8),
            // Figma: Title/18/SemiBold — 28 tracking -0.5.
            Text(title, style: AppText.title18),
            for (final child in children) ...[
              const SizedBox(height: 16),
              child,
            ],
          ],
        ),
      ),
    );
  }
}
