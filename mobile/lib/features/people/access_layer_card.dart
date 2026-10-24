import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

/// A card that shows one layer of the information of a person (*Public
/// information*, *Friends-only circle*): an icon and a pill on the top row, the
/// title under them, and then the content.
///
/// Figma: the cards of `17:49214` and `17:49266`, 350 wide: the card color, corners
/// of 12, 16 inside and 16 between the parts. The top row is 26 high (the icon of
/// 20 on the left, the [pill] on the right) and the title is 8 under it (Title/18).
///
/// ```dart
/// AccessLayerCard(
///   iconAsset: 'assets/icons/globe_20.svg',
///   iconColor: AppColors.statusSuccess,
///   pill: StatusPill.success(text: 'Everyone'),
///   title: 'Public information',
///   children: [Text(bio)],
/// )
/// ```
class AccessLayerCard extends StatelessWidget {
  const AccessLayerCard({
    super.key,
    required this.iconAsset,
    required this.iconColor,
    required this.pill,
    required this.title,
    required this.children,
  });

  /// The SVG file of `assets/icons` on the left of the top row (20 pixels).
  final String iconAsset;

  /// The color of the icon.
  final Color iconColor;

  /// The small label on the right of the top row.
  final Widget pill;

  /// The name of the layer.
  final String title;

  /// What is under the title. 16 pixels of space are put between the parts.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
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
