import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_layout.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/responsive_layout.dart';

/// The first row of the Home page: the day in small capital letters (*TUESDAY · 27
/// OCTOBER*), the greeting under it (*Good evening, Maya*) with the first name in teal, and
/// the chip *Synced* on the right.
///
/// Figma: the first *Container* of `1:782`. The day is Inter Medium 12 (a line of 16, tracking
/// 1.2, soft); the greeting is 2 under it, Plus Jakarta Sans Semi Bold 22 (a line of 30,
/// tracking -0.55). The chip is in the middle of the height. Refined for Sala de Musica: the
/// day is a calm label with no dot (the chip is the only status), the name of the user is
/// teal, and **a wide page** (600 and more, by the room of this row) writes the greeting in
/// Plus Jakarta Sans 28.
class HomeGreeting extends StatelessWidget {
  const HomeGreeting({
    super.key,
    required this.day,
    required this.greeting,
    this.highlight,
    this.status,
  });

  /// The small line, already in capital letters.
  final String day;

  /// *Good evening, Maya*.
  final String greeting;

  /// The part of [greeting] that is teal (the first name), or `null`: all the greeting has
  /// the main text color. It must be the end of [greeting].
  final String? highlight;

  /// The chip on the right ([SyncChip]). `null`: nothing.
  final Widget? status;

  /// The room that a row needs to write the greeting in the big size.
  static const double wideMinWidth = 600;

  @override
  Widget build(BuildContext context) {
    return ResponsiveBuilder(
      builder: (context, size) {
        final wide = size.atLeast(WindowSize.medium);
        final base = wide
            ? AppText.title28.copyWith(height: 36 / 28, letterSpacing: -0.7)
            : AppText.title22.copyWith(height: 30 / 22, letterSpacing: -0.55);
        final name = highlight;
        final split =
            name != null && name.isNotEmpty && greeting.endsWith(name);
        return Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    day,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.label.copyWith(
                      color: AppColors.textSoft,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  if (split)
                    Text.rich(
                      TextSpan(
                        style: base,
                        children: [
                          TextSpan(
                            text: greeting.substring(
                              0,
                              greeting.length - name.length,
                            ),
                          ),
                          TextSpan(
                            text: name,
                            style: base.copyWith(
                              color: AppColors.actionPrimary,
                            ),
                          ),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    )
                  else
                    Text(
                      greeting,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: base,
                    ),
                ],
              ),
            ),
            if (status != null) ...[const SizedBox(width: 12), status!],
          ],
        );
      },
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

/// The small round chip *Synced* of the Home page: a dot and the word, on the chip color with
/// a thin line. The dot is green with a soft halo when the data came, and muted otherwise.
///
/// Figma: `1:791`, fully round, 10 at the sides and 4 above and under, the word Inter Medium
/// 12 (a line of 16, tracking 0.24). Refined for Sala de Musica: a dot of 8 with a halo in
/// place of the signal icon, and the thin line of the surfaces. It is 24 high and about 75
/// wide, so on a phone of 320 the greeting still has the room for a first name.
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
    final dot = synced ? AppColors.statusSuccess : AppColors.textMuted;
    return Semantics(
      container: true,
      label: label,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfaceChip,
          borderRadius: BorderRadius.circular(9999),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(9, 4, 11, 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // The dot, with a soft halo of the same color around it.
              DecoratedBox(
                decoration: BoxDecoration(
                  color: dot,
                  shape: BoxShape.circle,
                  boxShadow: AppShadows.dotHalo(dot),
                ),
                child: const SizedBox(width: 8, height: 8),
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
