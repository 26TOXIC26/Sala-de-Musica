import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../core/format/duration_text.dart';

class PlaybackTimeline extends StatefulWidget {
  const PlaybackTimeline({
    super.key,
    required this.position,
    required this.duration,
    this.onSeek,
  });

  final Duration position;

  final Duration duration;

  final ValueChanged<Duration>? onSeek;

  static const Duration step = Duration(seconds: 5);

  @override
  State<PlaybackTimeline> createState() => _PlaybackTimelineState();
}

class _PlaybackTimelineState extends State<PlaybackTimeline> {
  double? _drag;

  Duration _placeOf(double share) {
    return Duration(
      milliseconds: (share * widget.duration.inMilliseconds).round(),
    );
  }

  double _shareAt(double dx, double width) {
    return (dx / width).clamp(0.0, 1.0);
  }

  void _seekTo(Duration place) {
    if (widget.duration <= Duration.zero) return;
    widget.onSeek!(place);
  }

  void _seekBy(Duration change) {
    final place = widget.position + change;
    final cut = place < Duration.zero
        ? Duration.zero
        : (place > widget.duration ? widget.duration : place);
    _seekTo(cut);
  }

  @override
  Widget build(BuildContext context) {
    final seeking = widget.onSeek != null;
    final share = _drag ?? durationShare(widget.position, widget.duration);
    final shown = _drag == null ? widget.position : _placeOf(share);
    final played = durationText(shown.inSeconds);
    final length = durationText(
      (widget.duration.inMilliseconds / 1000).round(),
    );
    final timeStyle = AppText.body12.copyWith(
      color: AppColors.textSoft,
      letterSpacing: 0.12,
    );

    final line = Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 4),
      child: SizedBox(
        height: 16,
        child: LayoutBuilder(
          builder: (context, box) {
            return Stack(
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
    );

    return Semantics(
      label: 'Playback position',
      value: '$played of $length',
      slider: seeking,
      increasedValue: seeking
          ? durationText((widget.position + PlaybackTimeline.step).inSeconds)
          : null,
      decreasedValue: seeking
          ? durationText((widget.position - PlaybackTimeline.step).inSeconds)
          : null,
      onIncrease: seeking ? () => _seekBy(PlaybackTimeline.step) : null,
      onDecrease: seeking ? () => _seekBy(-PlaybackTimeline.step) : null,
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (seeking)
              LayoutBuilder(
                builder: (context, box) {
                  return MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: (details) => _seekTo(
                        _placeOf(
                          _shareAt(details.localPosition.dx, box.maxWidth),
                        ),
                      ),
                      onHorizontalDragStart: (details) => setState(
                        () => _drag = _shareAt(
                          details.localPosition.dx,
                          box.maxWidth,
                        ),
                      ),
                      onHorizontalDragUpdate: (details) => setState(
                        () => _drag = _shareAt(
                          details.localPosition.dx,
                          box.maxWidth,
                        ),
                      ),
                      onHorizontalDragEnd: (_) {
                        final share = _drag;
                        setState(() => _drag = null);
                        if (share != null) _seekTo(_placeOf(share));
                      },
                      child: line,
                    ),
                  );
                },
              )
            else
              line,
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
    );
  }
}
