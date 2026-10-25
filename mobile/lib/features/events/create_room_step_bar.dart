import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

/// The line at the top of the Create Room page: `STEP 1 OF 2` on the left, what the
/// step is about on the right, and a thin bar under them that is filled as far as the
/// step.
///
/// Figma: `1:1101`, 350 x 34: 4 above, a line of 16, then the bar (6 high, 8 under the
/// line, the chip color, fully round, filled in cyan: 175 of 350 at step 1 of 2).
class CreateRoomStepBar extends StatelessWidget {
  const CreateRoomStepBar({
    super.key,
    this.step = 1,
    this.total = 2,
    this.caption = 'Room Details & Voting Rules',
  }) : assert(total > 0 && step >= 0 && step <= total);

  /// The step that the user is on (1 is the first).
  final int step;

  /// How many steps there are.
  final int total;

  /// What this step is about.
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      // A screen reader says it as one sentence, not as the two texts and a bar.
      label: 'Step $step of $total. $caption',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  // Figma writes it in capital letters, so we do too.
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
                    // Inter Medium 12, a line of 16, tracking 0.24, soft.
                    style: AppText.body12Medium.copyWith(
                      color: AppColors.textSoft,
                      height: 16 / 12,
                      letterSpacing: 0.24,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _Bar(fraction: step / total),
          ],
        ),
      ),
    );
  }
}

/// The bar: 6 high, the chip color, a cyan part from the left.
class _Bar extends StatelessWidget {
  const _Bar({required this.fraction});

  final double fraction;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 6,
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
                child: const SizedBox(height: 6),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
