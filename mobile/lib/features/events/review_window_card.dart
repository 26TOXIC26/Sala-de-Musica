import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../core/format/event_time_text.dart';
import 'review_card.dart';

/// The card *Broadcast Window* of the review page: how long the room is open, and when.
///
/// Figma: `1:418`, 350 wide, 16 around the content and 8 between its blocks. The first
/// line has a tile of 32 with a clock, the title (14, a line of 20), the line under it,
/// and on the right the length (*5 Hours Live*). Under it a box (the chip color, 8
/// around) with *Broadcast Period* and the day and the hours in Plus Jakarta Sans 18, and
/// a small icon on the right.
///
/// **Not drawn:** the line *Session playlist automatically recorded to your Crate
/// Library* (the backend does not do that). The line under the title says *Session
/// duration* and not *Session duration & archiving*.
class ReviewWindowCard extends StatelessWidget {
  const ReviewWindowCard({
    super.key,
    required this.start,
    required this.end,
    required this.now,
  });

  /// When the room opens and when it closes.
  final DateTime start;
  final DateTime end;

  /// The time to count the day from (`Tonight`, `Tomorrow`...).
  final DateTime now;

  /// The words of the box: `Tonight · 9:00 PM — 2:00 AM`, and `+1 Day` after the close
  /// when it is on another day.
  static String periodText(DateTime start, DateTime end, DateTime now) {
    final more = closeDayText(start, end);
    return '${dayWordText(start, now: now)} · ${timeOfDayText(start)} — '
        '${timeOfDayText(end)}${more == null ? '' : ' $more'}';
  }

  @override
  Widget build(BuildContext context) {
    return ReviewCard(
      shadows: AppShadows.playerHeader,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceChip,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: SizedBox(
                    width: 32,
                    height: 32,
                    child: Center(
                      child: SvgPicture.asset(
                        // The same clock as the heading of the times, a little smaller.
                        'assets/icons/schedule_17.svg',
                        width: 15,
                        height: 15,
                        colorFilter: const ColorFilter.mode(
                          AppColors.actionPrimary,
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Broadcast Window',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        // Inter SemiBold 14, a line of 20, tracking 0.14.
                        style: AppText.body14SemiBold.copyWith(
                          height: 20 / 14,
                          letterSpacing: 0.14,
                        ),
                      ),
                      Text(
                        'Session duration',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        // Inter Regular 12, a line of 18, tracking 0.12, soft.
                        style: AppText.body12.copyWith(
                          color: AppColors.textSoft,
                          letterSpacing: 0.12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${durationText(end.difference(start))} Live',
                  maxLines: 1,
                  // Inter SemiBold 14, a line of 16, tracking 0.28.
                  style: AppText.body14SemiBold.copyWith(
                    height: 16 / 14,
                    letterSpacing: 0.28,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.surfaceChip,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Broadcast Period',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            // Inter Medium 12, a line of 16, tracking 0.24, soft.
                            style: AppText.body12Medium.copyWith(
                              color: AppColors.textSoft,
                              height: 16 / 12,
                              letterSpacing: 0.24,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            periodText(start, end, now),
                            // Plus Jakarta Sans SemiBold 18, a line of 24, tracking -0.09.
                            style: AppText.title18.copyWith(
                              height: 24 / 18,
                              letterSpacing: -0.09,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    SvgPicture.asset(
                      'assets/icons/nightlife_17.svg',
                      width: 17.5,
                      height: 12.5,
                      colorFilter: const ColorFilter.mode(
                        AppColors.actionPrimary,
                        BlendMode.srcIn,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
