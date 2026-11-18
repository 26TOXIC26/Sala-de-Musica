import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

class CreateRoomStepBar extends StatelessWidget {
  const CreateRoomStepBar({
    super.key,
    this.step = 1,
    this.total = 2,
    this.caption = 'Room Details & Voting Rules',
  }) : assert(total > 0 && step >= 0 && step <= total);

  final int step;

  final int total;

  final String caption;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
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
