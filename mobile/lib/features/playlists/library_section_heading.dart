import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

/// The small title of a section of the Library (*RECENTLY EDITED*, and the next sections
/// of 5.5): an icon, and the words in capitals.
///
/// Figma: `1:2122`. The icon is 4 before the words; the words are Inter Semi Bold 14 (a line
/// of 20, tracking 0.35, in the main text color). Something can be put on the right with
/// [trailing] (the next sections have *View all (10)* and *3 crates* there).
class LibrarySectionHeading extends StatelessWidget {
  const LibrarySectionHeading({
    super.key,
    required this.text,
    this.iconAsset,
    this.iconSize,
    this.iconColor = AppColors.actionPrimary,
    this.trailing,
  });

  /// The words, written in capitals.
  final String text;

  /// An SVG file of `assets/icons`, before the words.
  final String? iconAsset;

  /// The size of the icon, as Figma draws it.
  final Size? iconSize;

  final Color iconColor;

  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (iconAsset != null) ...[
          SvgPicture.asset(
            iconAsset!,
            width: iconSize?.width,
            height: iconSize?.height,
            colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
          ),
          const SizedBox(width: 4),
        ],
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            // Inter Semi Bold 14, a line of 20, tracking 0.35.
            style: AppText.body14SemiBold.copyWith(
              height: 20 / 14,
              letterSpacing: 0.35,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}
