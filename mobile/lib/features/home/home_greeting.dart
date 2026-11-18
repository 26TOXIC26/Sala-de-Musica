import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_layout.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/responsive_layout.dart';

class HomeGreeting extends StatelessWidget {
  const HomeGreeting({
    super.key,
    required this.day,
    required this.greeting,
    this.highlight,
    this.status,
  });

  final String day;

  final String greeting;

  final String? highlight;

  final Widget? status;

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

enum SyncState { synced, syncing, offline }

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
