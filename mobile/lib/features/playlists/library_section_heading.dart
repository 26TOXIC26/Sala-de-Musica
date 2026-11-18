import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

class LibrarySectionHeading extends StatelessWidget {
  const LibrarySectionHeading({
    super.key,
    required this.text,
    this.iconAsset,
    this.iconSize,
    this.iconColor = AppColors.actionPrimary,
    this.trailing,
  });

  final String text;

  final String? iconAsset;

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
