import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

enum SmallPillKind { primary, chip, outline }

class SmallPillButton extends StatelessWidget {
  const SmallPillButton({
    super.key,
    required this.label,
    required this.kind,
    required this.onPressed,
  });

  final String label;
  final SmallPillKind kind;

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final (background, color, weight) = switch (kind) {
      SmallPillKind.primary => (
        AppColors.accentCyan,
        AppColors.textOnPrimary,
        FontWeight.w600,
      ),
      SmallPillKind.chip => (
        AppColors.surfaceChip,
        AppColors.textPrimary,
        FontWeight.w500,
      ),
      SmallPillKind.outline => (
        AppColors.accentCyan.withValues(alpha: 0),
        AppColors.accentCyan,
        FontWeight.w600,
      ),
    };
    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: Opacity(
        opacity: onPressed == null ? 0.4 : 1,
        child: Material(
          color: background,
          shape: StadiumBorder(
            side: kind == SmallPillKind.outline
                ? const BorderSide(color: AppColors.accentCyan)
                : BorderSide.none,
          ),
          child: InkWell(
            onTap: onPressed,
            customBorder: const StadiumBorder(),
            child: SizedBox(
              height: 32,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: AppText.body12Medium.copyWith(
                      height: 20 / 12,
                      fontWeight: weight,
                      color: color,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
