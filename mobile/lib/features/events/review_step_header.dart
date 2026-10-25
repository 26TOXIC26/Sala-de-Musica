import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

/// The top of the review page: `STEP 2 OF 2` and *Review & Broadcast*, a full bar, then
/// the heading *Review Room Architecture* and one sentence under it.
///
/// Figma: `1:290`, 350 x 105: 4 above, the line of 16, 4, the bar of 4, 4, then 4 more
/// and the heading (22, a line of 30) and the sentence (12, a line of 19.5). This is not
/// the same block as the step line of step 1: its words are bigger and it has a heading.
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

  /// The words on the right of the line.
  final String caption;

  /// The big words under the bar.
  final String heading;

  /// The sentence under the heading.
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
            // A screen reader says it as one sentence, not as the two texts and a bar.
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
                      // Inter SemiBold 12, a line of 16, tracking 1.2, cyan.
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
                        // Inter SemiBold 14, a line of 16, tracking 0.28, soft.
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
          // 4 of gap and 4 of margin, then the heading.
          const SizedBox(height: 8),
          Text(
            heading,
            // Plus Jakarta Sans SemiBold 22, a line of 30, tracking -0.55.
            style: AppText.title22.copyWith(
              color: AppColors.textPrimary,
              height: 30 / 22,
              letterSpacing: -0.55,
            ),
          ),
          Text(
            sentence,
            // Inter Regular 12, a line of 19.5, tracking 0.12, soft. (Flutter rounds
            // the height of the paragraph up: two lines are 40 and not 39 like in
            // Figma, so what is under moves down by 1.)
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

/// The bar: 4 high, the chip color, a cyan part from the left.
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
