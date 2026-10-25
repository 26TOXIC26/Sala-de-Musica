import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

/// One of the two tiles of the time of the event (*Starts* and *Closes*): the small
/// label, the hour in big letters, and a small pill with the day.
///
/// Figma: `1:1192` and `1:1201`, 169 x 68 (half of 350 minus 6): the text-field color,
/// corners of 12, 12 inside. The label is Inter Medium 12 (a line of 16, tracking
/// 0.24, soft); 4 under it, the hour in Plus Jakarta Sans SemiBold 18 (a line of 24,
/// tracking -0.09) on the left and the day pill on the right (a line of 16 and 2
/// above and under, 8 on the sides, fully round). The pill of *Starts* is cyan on a
/// teal tint; the one of *Closes* is muted on the chip color.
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

  /// `Starts` or `Closes`.
  final String label;

  /// The hour, already written for the user (`8:00 PM`).
  final String time;

  /// The day, in a few characters (`Tonight`, `+1 Day`). `null` shows no pill.
  final String? day;

  /// `true`: the pill is cyan on a teal tint (*Starts*). `false`: muted (*Closes*).
  final bool dayIsAccent;

  /// A tap on the tile (it opens the pickers of the day and of the hour). `null` means:
  /// the tile is only a text.
  final VoidCallback? onTap;

  /// `true`: the tile has a line inside its edge in the error color (the time is wrong).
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
      // A screen reader says it as one sentence: "Starts, 8:00 PM, Tonight".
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
                  // Inside the edge: the line does not move the text.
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
