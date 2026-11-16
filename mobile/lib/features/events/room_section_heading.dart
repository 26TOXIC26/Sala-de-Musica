import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

/// The heading of a block of the Create Room form (*Room Identity*, *Time & Spatial
/// Anchor*): a cyan icon, 8, then the name in Plus Jakarta Sans SemiBold 18 (a line
/// of 24, tracking -0.45). It is 24 high.
///
/// Figma: `1:1113`, `1:1185` and `1:1229`. The icon has the size of its file
/// ([iconSize]). *Democratic Voting Rules* has a small cyan word on the right
/// ([trailing]: Inter Medium 12, a line of 16, tracking 0.24).
///
/// A heading narrower than [trailingMinWidth] (only a phone of 320, 280 inside) leaves
/// the small word out: it only decorates, and the name would end with "…" beside it.
class RoomSectionHeading extends StatelessWidget {
  const RoomSectionHeading({
    super.key,
    required this.iconAsset,
    required this.iconSize,
    required this.title,
    this.trailing,
  });

  /// An SVG file of `assets/icons`.
  final String iconAsset;

  /// The size of the icon: the numbers of Figma.
  final Size iconSize;

  /// The name of the block.
  final String title;

  /// A small word on the right, or `null`.
  final String? trailing;

  /// The narrowest heading that shows the [trailing] word. A 360 or a 375 (320 and 335
  /// inside) are over it: they keep the heading of Figma.
  static const double trailingMinWidth = 300;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 24,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final word = constraints.maxWidth < trailingMinWidth
              ? null
              : trailing;
          return Row(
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
              // The title takes the room that the icon and the word on the right
              // leave, and stays on the left of it.
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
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
              ),
              if (word != null) ...[
                const SizedBox(width: 12),
                Text(
                  word,
                  maxLines: 1,
                  style: AppText.body12Medium.copyWith(
                    color: AppColors.actionPrimary,
                    height: 16 / 12,
                    letterSpacing: 0.24,
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
