import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

/// The heading of a block of the Create Room form (*Room Identity*, *Time & Spatial
/// Anchor*): a cyan icon, 8, then the name in Plus Jakarta Sans SemiBold 18 (a line
/// of 24, tracking -0.45). It is 24 high.
///
/// Figma: `1:1113` and `1:1185`. The icon has the size of its file ([iconSize]).
class RoomSectionHeading extends StatelessWidget {
  const RoomSectionHeading({
    super.key,
    required this.iconAsset,
    required this.iconSize,
    required this.title,
  });

  /// An SVG file of `assets/icons`.
  final String iconAsset;

  /// The size of the icon: the numbers of Figma.
  final Size iconSize;

  /// The name of the block.
  final String title;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 24,
      child: Row(
        children: [
          SvgPicture.asset(
            iconAsset,
            width: iconSize.width,
            height: iconSize.height,
            colorFilter: const ColorFilter.mode(
              AppColors.actionPrimary,
              BlendMode.srcIn,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.title18.copyWith(
                height: 24 / 18,
                letterSpacing: -0.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
