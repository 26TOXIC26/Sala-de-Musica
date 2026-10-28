import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';

/// The first row of the Home page: a small green dot with the day (*TUESDAY · 27
/// OCTOBER*), the greeting under it (*Good evening, Maya*), and the chip *Synced* on the
/// right.
///
/// Figma: the first *Container* of `1:782`, 350 x 48. The day is Inter Medium 12 (a line
/// of 16, tracking 0.6, soft) after a dot of 6 and 4 of space; the greeting is 2 under it,
/// Plus Jakarta Sans Semi Bold 22 (a line of 30, tracking -0.55). The chip is in the middle
/// of the height.
class HomeGreeting extends StatelessWidget {
  const HomeGreeting({
    super.key,
    required this.day,
    required this.greeting,
    this.status,
  });

  /// The small line, already in capital letters.
  final String day;

  /// *Good evening, Maya*.
  final String greeting;

  /// The chip on the right ([SyncChip]). `null`: nothing.
  final Widget? status;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const SizedBox(
                    width: 6,
                    height: 6,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.statusSuccess,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      day,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.label.copyWith(color: AppColors.textSoft),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                greeting,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.title22.copyWith(
                  height: 30 / 22,
                  letterSpacing: -0.55,
                ),
              ),
            ],
          ),
        ),
        if (status != null) ...[const SizedBox(width: 12), status!],
      ],
    );
  }
}

/// What the chip of the Home page says about the link with the backend.
enum SyncState {
  /// The data came: *Synced*, with the green signal.
  synced,

  /// The data is on its way: *Syncing*, with the signal in the muted color.
  syncing,

  /// The data could not be read: *Offline*, with the signal in the muted color.
  offline,
}

/// The small round chip *Synced* of the Home page.
///
/// Figma: `1:791`, the card color, fully round, 10 at the sides and 4 above and under, a
/// signal of 11.67 x 8.25 (green) and 6 of space before the word (Inter Medium 12, a line
/// of 16, tracking 0.24). Its shadow is `0 1 1` at 5% black (the app uses the shadow of a
/// small control, `0 1 2`).
class SyncChip extends StatelessWidget {
  const SyncChip({super.key, this.state = SyncState.synced});

  final SyncState state;

  @override
  Widget build(BuildContext context) {
    final synced = state == SyncState.synced;
    final (word, label) = switch (state) {
      SyncState.synced => ('Synced', 'Synced with the server'),
      SyncState.syncing => ('Syncing', 'Syncing with the server'),
      SyncState.offline => ('Offline', 'Offline: the server cannot be reached'),
    };
    return Semantics(
      container: true,
      label: label,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(9999),
          boxShadow: AppShadows.subtle,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SvgPicture.asset(
                'assets/icons/synced_12.svg',
                height: 8.25417,
                colorFilter: ColorFilter.mode(
                  synced ? AppColors.statusSuccess : AppColors.textMuted,
                  BlendMode.srcIn,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                word,
                style: AppText.body12Medium.copyWith(
                  height: 16 / 12,
                  letterSpacing: 0.24,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
