import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import 'app_button.dart';

enum SecondaryButtonKind { chip, outline, danger, card, compact }

class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = SecondaryButtonKind.chip,
    this.iconAsset,
    this.iconColor,
    this.gap = 6,
    this.letterSpacing,
    this.isLoading = false,
    this.statesController,
  });

  final String label;

  final VoidCallback? onPressed;

  final SecondaryButtonKind kind;

  final String? iconAsset;

  final Color? iconColor;

  final double gap;

  final double? letterSpacing;

  final bool isLoading;

  final WidgetStatesController? statesController;

  @override
  Widget build(BuildContext context) {
    switch (kind) {
      case SecondaryButtonKind.chip:
        return _build(
          textStyle: AppText.body12Medium.copyWith(height: 20 / 12),
          foreground: AppColors.textPrimary,
          background: AppColors.surfaceChip,
          size: AppButtonSize.small,
        );
      case SecondaryButtonKind.outline:
        return _build(
          textStyle: AppText.body12SemiBold,
          foreground: AppColors.actionPrimary,
          background: AppColors.surfaceTransparent,
          border: AppColors.actionPrimary,
          size: AppButtonSize.small,
        );
      case SecondaryButtonKind.danger:
        return _build(
          textStyle: AppText.body14SemiBold.copyWith(height: 20 / 14),
          foreground: AppColors.textError,
          background: AppColors.surfaceTransparent,
          border: AppColors.textError,
          size: AppButtonSize.large,
        );
      case SecondaryButtonKind.card:
        return _build(
          textStyle: AppText.body14Medium.copyWith(height: 20 / 14),
          foreground: AppColors.textPrimary,
          background: AppColors.surfaceCard,
          size: AppButtonSize.large,
          height: 50,
        );
      case SecondaryButtonKind.compact:
        return _build(
          textStyle: AppText.body14SemiBold.copyWith(height: 20 / 14),
          foreground: AppColors.textPrimary,
          background: AppColors.surfaceCard,
          size: AppButtonSize.large,
          height: 40,
          radius: 8,
          horizontalPadding: 8,
          shadows: AppShadows.subtle,
        );
    }
  }

  Widget _build({
    required TextStyle textStyle,
    required Color foreground,
    required Color background,
    required AppButtonSize size,
    Color? border,
    double? height,
    double? radius,
    double? horizontalPadding,
    List<BoxShadow> shadows = const [],
  }) {
    final large = size == AppButtonSize.large;

    return AppButtonBase(
      label: label,
      onPressed: onPressed,
      isLoading: isLoading,
      statesController: statesController,
      iconAsset: iconAsset,
      iconColor: iconColor ?? foreground,
      gap: gap,
      textStyle: textStyle.copyWith(letterSpacing: letterSpacing),
      foreground: foreground,
      background: background,
      border: border,
      height: height ?? (large ? 52 : 32),
      radius: radius ?? (large ? 14 : 999),
      shadows: shadows,
      fillWidth: large,
      horizontalPadding: horizontalPadding ?? (large ? 16 : 12),
    );
  }
}
