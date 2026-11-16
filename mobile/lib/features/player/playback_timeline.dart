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
/// With [onSeek] the line can be used: a tap on it, or a drag along it, moves the
/// preview. The place that reacts is the width of the line and 24 high (the line of 16
/// with 4 over and 4 under it). During a drag the handle and the first time follow the
/// finger, and [onSeek] is called once, when the finger is lifted. A screen reader
/// finds a slider that goes 5 seconds forward or back. Without [onSeek] the line only
/// shows.
class PlaybackTimeline extends StatefulWidget {
  const PlaybackTimeline({
    super.key,
    required this.position,
    required this.duration,
    this.onSeek,
  });

  /// How far the preview is.
  final Duration position;

  /// How long the preview is.
  final Duration duration;

  /// Called with the place that the user chose. `null` makes the line only show.
  final ValueChanged<Duration>? onSeek;

  /// How far a screen reader goes with one *increase* or *decrease*.
  static const Duration step = Duration(seconds: 5);

  @override
  State<PlaybackTimeline> createState() => _PlaybackTimelineState();
}

class _PlaybackTimelineState extends State<PlaybackTimeline> {
  /// Where the finger is, from 0 to 1, while the user drags. `null` the rest of the
  /// time.
  double? _drag;

  /// The place of a share of the length.
  Duration _placeOf(double share) {
    return Duration(
      milliseconds: (share * widget.duration.inMilliseconds).round(),
    );
  }

  /// The share of the line that is at [dx] pixels from its left edge.
  double _shareAt(double dx, double width) {
    return (dx / width).clamp(0.0, 1.0);
  }

  void _seekTo(Duration place) {
    // A preview whose length is not known has no place to go to.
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
    // During a drag the first time is the place under the finger.
    final shown = _drag == null ? widget.position : _placeOf(share);
    final played = durationText(shown.inSeconds);
    // The length is rounded: a Deezer preview is 29.99 seconds long, and it must say
    // 0:30. (The time that was played is cut: 29.5 seconds is still 0:29.)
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
    );

    return Semantics(
      // A screen reader says *Playback position, 0:12 of 0:30*. With [onSeek] it is a
      // slider: *increase* goes 5 seconds on, *decrease* 5 seconds back.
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
              // The width is known here: a finger gives a place in pixels.
              LayoutBuilder(
                builder: (context, box) {
                  // On a computer the mouse shows the hand over the line: a click
                  // moves the preview too.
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
