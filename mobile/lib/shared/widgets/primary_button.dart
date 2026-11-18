import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import 'app_button.dart';

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.size = AppButtonSize.large,
    this.iconAsset,
    this.gap = 6,
    this.letterSpacing,
    this.isLoading = false,
    this.statesController,
  });

  final String label;

  final VoidCallback? onPressed;

  final AppButtonSize size;

  final String? iconAsset;

  final double gap;

  final double? letterSpacing;

  final bool isLoading;

  final WidgetStatesController? statesController;

  @override
  Widget build(BuildContext context) {
    final large = size == AppButtonSize.large;

    return AppButtonBase(
      label: label,
      onPressed: onPressed,
      isLoading: isLoading,
      statesController: statesController,
      iconAsset: iconAsset,
      iconColor: AppColors.textOnPrimary,
      gap: gap,
      background: AppColors.actionPrimary,
      foreground: AppColors.textOnPrimary,
      textStyle:
          (large
                  ? AppText.body14SemiBold.copyWith(height: 20 / 14)
                  : AppText.body12SemiBold)
              .copyWith(letterSpacing: letterSpacing),
      height: large ? 52 : 32,
      radius: large ? 14 : 999,
      fillWidth: large,
      horizontalPadding: large ? 16 : 12,
      shadows: large ? AppShadows.primaryGlow : const [],
    );
  }
}
