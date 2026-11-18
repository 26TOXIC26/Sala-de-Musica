import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

class RoomSectionHeading extends StatelessWidget {
  const RoomSectionHeading({
    super.key,
    required this.iconAsset,
    required this.iconSize,
    required this.title,
    this.trailing,
  });

  final String iconAsset;

  final Size iconSize;

  final String title;

  final String? trailing;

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
