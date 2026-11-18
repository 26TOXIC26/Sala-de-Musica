import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/small_pill_button.dart';

class HomeEmptyCard extends StatelessWidget {
  const HomeEmptyCard({
    super.key,
    required this.iconAsset,
    required this.message,
    required this.hint,
    required this.actionLabel,
    required this.onAction,
  });

  final String iconAsset;

  final String message;

  final String hint;

  final String actionLabel;
  final VoidCallback? onAction;

  static const double wideMinWidth = 560;

  @override
  Widget build(BuildContext context) {
    final action = SmallPillButton(
      label: actionLabel,
      kind: SmallPillKind.outline,
      onPressed: onAction,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide =
            constraints.hasBoundedWidth && constraints.maxWidth >= wideMinWidth;
        final words = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message,
              style: AppText.body14Medium.copyWith(
                height: 20 / 14,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              hint,
              style: AppText.body12.copyWith(
                height: 18 / 12,
                letterSpacing: 0.12,
                color: AppColors.textSoft,
              ),
            ),
            if (!wide) ...[const SizedBox(height: 12), action],
          ],
        );
        return DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfaceChip,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: wide
                  ? CrossAxisAlignment.center
                  : CrossAxisAlignment.start,
              children: [
                _IconSquare(asset: iconAsset),
                const SizedBox(width: 14),
                Expanded(child: words),
                if (wide) ...[const SizedBox(width: 16), action],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _IconSquare extends StatelessWidget {
  const _IconSquare({required this.asset});

  final String asset;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: 44,
        height: 44,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfaceTealTint,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.actionPrimary.withValues(alpha: 0.25),
            ),
          ),
          child: Center(
            child: SvgPicture.asset(
              asset,
              height: 20,
              colorFilter: const ColorFilter.mode(
                AppColors.accentCyan,
                BlendMode.srcIn,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
