import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

class ReviewStepHeader extends StatelessWidget {
  const ReviewStepHeader({
    super.key,
    this.step = 2,
    this.total = 2,
    this.caption = 'Review & Broadcast',
    this.heading = 'Review Room Architecture',
    required this.sentence,
  }) : assert(total > 0 && step >= 0 && step <= total);

  final int step;
  final int total;

  final String caption;

  final String heading;

  final String sentence;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            label: 'Step $step of $total. $caption',
            excludeSemantics: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'STEP $step OF $total',
                      maxLines: 1,
                      style: AppText.body12SemiBold.copyWith(
                        color: AppColors.actionPrimary,
                        height: 16 / 12,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body14SemiBold.copyWith(
                          color: AppColors.textSoft,
                          height: 16 / 14,
                          letterSpacing: 0.28,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                _Bar(fraction: step / total),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            heading,
            style: AppText.title22.copyWith(
              color: AppColors.textPrimary,
              height: 30 / 22,
              letterSpacing: -0.55,
            ),
          ),
          Text(
            sentence,
            style: AppText.body12.copyWith(
              color: AppColors.textSoft,
              height: 19.5 / 12,
              letterSpacing: 0.12,
            ),
          ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.fraction});

  final double fraction;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 4,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfaceChip,
          borderRadius: BorderRadius.circular(999),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: fraction,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.actionPrimary,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const SizedBox(height: 4),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
