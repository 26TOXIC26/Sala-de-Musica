import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../core/format/duration_text.dart';

/// The progress line of the Now Playing page: a line of 4, a round handle of 12 on
/// the played part, and under it the time that was played (left) and the length
/// (right).
///
/// Figma: `1:2001`, 350 x 42. The line is the card color, the played part and the
/// handle are the main cyan (the handle has a glow). The times are Inter Regular 12
/// (a line of 18, spacing 0.12) in the soft color.
///
/// For now it only shows. (Moving the handle comes in mini phase 3.6.)
class PlaybackTimeline extends StatelessWidget {
  const PlaybackTimeline({
    super.key,
    required this.position,
    required this.duration,
  });

  /// How far the preview is.
  final Duration position;

  /// How long the preview is.
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final share = durationShare(position, duration);
    final played = durationText(position.inSeconds);
    final length = durationText(duration.inSeconds);
    final timeStyle = AppText.body12.copyWith(
      color: AppColors.textSoft,
      letterSpacing: 0.12,
    );

    return Semantics(
      // A screen reader says *Playback position, 0:12 of 0:30*.
      label: 'Playback position',
      value: '$played of $length',
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 16,
                child: LayoutBuilder(
                  builder: (context, box) {
                    return Stack(
                      // The handle is half outside of the line at the two ends.
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          left: 0,
                          right: 0,
                          top: 6,
                          height: 4,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: ColoredBox(
                              color: AppColors.surfaceCard,
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: FractionallySizedBox(
                                  widthFactor: share,
                                  heightFactor: 1,
                                  child: const ColoredBox(
                                    color: AppColors.actionPrimary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          // The middle of the handle is the end of the played part.
                          left: share * box.maxWidth - 6,
                          top: 2,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: AppColors.actionPrimary,
                              shape: BoxShape.circle,
                              boxShadow: AppShadows.scrubberGlow,
                            ),
                            child: const SizedBox(width: 12, height: 12),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(played, style: timeStyle),
                  Text(length, style: timeStyle),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
