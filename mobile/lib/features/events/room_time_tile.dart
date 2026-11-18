import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

class RoomTimeTile extends StatelessWidget {
  const RoomTimeTile({
    super.key,
    required this.label,
    required this.time,
    this.day,
    this.dayIsAccent = false,
    this.onTap,
    this.hasProblem = false,
  });

  final String label;

  final String time;

  final String? day;

  final bool dayIsAccent;

  final VoidCallback? onTap;

  final bool hasProblem;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(12);
    final content = Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label,
            maxLines: 1,
            style: AppText.body12Medium.copyWith(
              color: AppColors.textSoft,
              height: 16 / 12,
              letterSpacing: 0.24,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  time,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.title18.copyWith(
                    height: 24 / 18,
                    letterSpacing: -0.09,
                  ),
                ),
              ),
              if (day != null) ...[
                const SizedBox(width: 8),
                _DayPill(text: day!, isAccent: dayIsAccent),
              ],
            ],
          ),
        ],
      ),
    );
    return Semantics(
      container: true,
      button: onTap != null,
      onTap: onTap,
      label: [label, time, ?day].join(', '),
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfaceTextField,
          borderRadius: borderRadius,
          border: hasProblem
              ? Border.all(
                  color: AppColors.textError,
                  width: 1.5,
                  strokeAlign: BorderSide.strokeAlignInside,
                )
              : null,
        ),
        child: onTap == null
            ? content
            : Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: onTap,
                  borderRadius: borderRadius,
                  child: content,
                ),
              ),
      ),
    );
  }
}

class _DayPill extends StatelessWidget {
  const _DayPill({required this.text, required this.isAccent});

  final String text;
  final bool isAccent;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isAccent ? AppColors.surfaceTealTint : AppColors.surfaceChip,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Text(
          text,
          maxLines: 1,
          style: AppText.body12Medium.copyWith(
            color: isAccent ? AppColors.actionPrimary : AppColors.textMuted,
            height: 16 / 12,
            letterSpacing: 0.24,
          ),
        ),
      ),
    );
  }
}
