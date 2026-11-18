import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';

class LibraryCyanButton extends StatelessWidget {
  const LibraryCyanButton({
    super.key,
    required this.label,
    required this.iconAsset,
    required this.iconSize,
    this.horizontalPadding = 16,
    this.expanded = false,
    this.onPressed,
  });

  final String label;

  final String iconAsset;

  final Size iconSize;

  final double horizontalPadding;

  final bool expanded;

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(12);
    return Semantics(
      container: true,
      button: true,
      enabled: true,
      label: label,
      onTap: onPressed,
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            boxShadow: AppShadows.floating,
          ),
          child: Material(
            color: AppColors.actionPrimary,
            borderRadius: borderRadius,
            child: InkWell(
              onTap: onPressed,
              borderRadius: borderRadius,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: horizontalPadding,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SvgPicture.asset(
                      iconAsset,
                      width: iconSize.width,
                      height: iconSize.height,
                      colorFilter: const ColorFilter.mode(
                        AppColors.textOnPrimary,
                        BlendMode.srcIn,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      label,
                      maxLines: 1,
                      style: AppText.body14SemiBold.copyWith(
                        color: AppColors.textOnPrimary,
                        height: 20 / 14,
                        letterSpacing: 0.14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
