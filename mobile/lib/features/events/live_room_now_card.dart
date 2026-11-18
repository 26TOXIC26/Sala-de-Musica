import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_image.dart';
import '../../shared/widgets/live_badge.dart';
import 'event_cover_placeholder.dart';

/// The big card of the live room: the song with the most votes, with its cover, a
/// disc that peeks out behind it, its name, a progress line, and the buttons.
///
/// Figma: `1:1398`, 350 x 428, the chip color, corners of 12, 16 inside, 16 between its
/// blocks, the shadow of a floating card. Two soft glows (cyan top right, light blue
/// bottom left, 176 wide, blurred) sit behind the content and the card cuts what goes
/// outside. The cover is 176 (corners of 8) in the middle, and a disc of 176 (four
/// circles: the page color, the card color, the page color, cyan with a hole) comes out
/// of it on the right. Under it: the title (Plus Jakarta Sans SemiBold 18) and the artist
/// (Inter 14, soft); the progress line (8 high, a handle of 12) and the times; and the
/// round buttons, a heart of 44 and a play button of 48, on the right.
///
/// **Not drawn, because the backend has nothing for them:** the badge *ON AIR*, the
/// button *Suggest Skip 2/5* (no skip votes), and the button with the three dots. **The
/// heart does nothing yet** (nothing in the backend stores a like). **The play button plays
/// the preview of the song** (4.19) in a card that stands alone: it shows a pause while the
/// preview plays and a small spinner while it is fetched, and the line and the two times
/// follow the preview.
///
/// **In a live room there is no play button** ([playButton] `false`): the room plays by its clock and
/// nobody can stop it, so the badge *LIVE* ([isLive]) is where the button was. The line and the two times
/// follow the sound of the room.
///
/// **A wide card puts the cover beside the song** (bonus VI.1): from [sideMinWidth]
/// (the column of a tablet) the cover and its disc are on the left and the song, the
/// line and the buttons on the right, so the card is about half as high and the queue
/// comes sooner. The card decides it from its own width, so a phone (350) always gets
/// the Figma card. A low window asks for the [short] card.
class LiveRoomNowCard extends StatelessWidget {
  const LiveRoomNowCard({
    super.key,
    required this.title,
    required this.artist,
    this.cover,
    this.progress = 0,
    this.elapsed = '0:00',
    this.length = '0:30',
    this.isPlaying = false,
    this.isPreparing = false,
    this.onHeart,
    this.onPlay,
    this.playButton = true,
    this.isLive = false,
    this.short = false,
  });

  /// The narrowest card that puts the cover beside the song. A narrower card (a
  /// phone) has the cover on top, like Figma.
  static const double sideMinWidth = 520;

  /// The cover of the [short] card: smaller, and with no disc.
  static const double shortCoverSize = 120;

  final String title;
  final String artist;

  /// The cover. `null` shows a music note on a dark tile.
  final ImageProvider? cover;

  /// How far the song is, from 0 to 1.
  final double progress;

  /// The two times under the line.
  final String elapsed;
  final String length;

  /// `true`: the preview plays, so the round button shows *pause*.
  final bool isPlaying;

  /// `true`: the preview is being fetched, so the round button shows a small spinner.
  final bool isPreparing;

  /// The heart. `null` means that it does nothing yet.
  final VoidCallback? onHeart;

  /// The play button. `null` means that it does nothing yet.
  final VoidCallback? onPlay;

  /// `false`: no play button (a live room plays by itself and nobody can stop it).
  final bool playButton;

  /// `true`: the song plays in a live room, on the clock of the room: the badge *LIVE* is shown.
  final bool isLive;

  /// `true`: the low card of a low window (bonus VI.1: a phone held sideways, or a
  /// window of a computer too low for the Figma card): a smaller cover
  /// ([shortCoverSize], no disc) on the left and the song beside it, whatever the
  /// width, so the card leaves the height of the window to the rest of the room.
  final bool short;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfaceChip,
            borderRadius: BorderRadius.circular(12),
            boxShadow: AppShadows.floating,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Stack(
              children: [
                const Positioned(
                  right: -64,
                  top: -64,
                  child: _Glow(color: _GlowColor.cyan),
                ),
                const Positioned(
                  left: -64,
                  bottom: -64,
                  child: _Glow(color: _GlowColor.blue),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: short || width >= sideMinWidth
                      ? _sideContent()
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // The cover is in the middle of the 16 of each side.
                            _CoverStack(
                              cover: cover,
                              left:
                                  (width - 2 * 16 - _CoverStack.coverSize) / 2,
                            ),
                            const SizedBox(height: 16),
                            _TrackInfo(title: title, artist: artist),
                            const SizedBox(height: 16),
                            _progress(),
                            const SizedBox(height: 16),
                            _buttons(),
                          ],
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// The wide and the [short] card: the cover on the left, and beside it the
  /// song, the line and the buttons, in the middle of the height of the cover.
  Widget _sideContent() {
    return Row(
      children: [
        if (short)
          _Cover(cover: cover, size: shortCoverSize)
        else
          // The disc peeks out of the cover on the right, like in the Figma card.
          _CoverStack(
            cover: cover,
            left: 0,
            width: _CoverStack.coverSize + _CoverStack.discPeek,
          ),
        const SizedBox(width: _sideGap),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _TrackInfo(title: title, artist: artist),
              SizedBox(height: short ? _shortGap : 16),
              _progress(),
              SizedBox(height: short ? _shortGap : 16),
              _buttons(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _progress() {
    return _Progress(progress: progress, elapsed: elapsed, length: length);
  }

  Widget _buttons() {
    return _Buttons(
      onHeart: onHeart,
      onPlay: onPlay,
      isPlaying: isPlaying,
      isPreparing: isPreparing,
      playButton: playButton,
      isLive: isLive,
    );
  }

  /// The space between the cover and the song, side by side.
  static const double _sideGap = 24;

  /// The space between the blocks of the [short] card (16 in the others): the low
  /// card keeps its play button above the bottom of the window.
  static const double _shortGap = 8;
}

enum _GlowColor { cyan, blue }

/// A soft round glow of 176, blurred (Figma: a blur of 32, which is a sigma of 16).
class _Glow extends StatelessWidget {
  const _Glow({required this.color});

  final _GlowColor color;

  @override
  Widget build(BuildContext context) {
    return ImageFiltered(
      imageFilter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
      child: SizedBox(
        width: 176,
        height: 176,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            // Both are the main colors at 10 percent: the teal tint and the warning
            // color at 10.
            color: color == _GlowColor.cyan
                ? AppColors.surfaceTealTint
                : AppColors.textWarning.withValues(alpha: 0.10),
          ),
        ),
      ),
    );
  }
}

/// The cover, with the disc that peeks out from behind it on the right. 192 high: 8
/// above and 8 under the cover.
///
/// [left] is where the cover starts (in the Figma card, the middle: 71 in a card of
/// 350). [width] is needed only where the space has no width of its own (in a row).
class _CoverStack extends StatelessWidget {
  const _CoverStack({required this.cover, required this.left, this.width});

  final ImageProvider? cover;
  final double left;
  final double? width;

  /// The cover is 176 square, and the disc comes out of it 24 on the right.
  static const double coverSize = 176;
  static const double discPeek = 24;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: 192,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // The disc is behind the cover: its middle is 112 from the left side of the
          // cover and in the middle of its height, so it peeks out 24 on the right.
          Positioned(left: left + discPeek, top: 8, child: const _Disc()),
          Positioned(
            left: left,
            top: 8,
            child: _Cover(cover: cover, size: coverSize),
          ),
        ],
      ),
    );
  }
}

/// The cover itself: corners of 8, the card color behind it, a big soft shadow. A
/// song with no cover (or a cover that cannot be loaded) shows a music note.
class _Cover extends StatelessWidget {
  const _Cover({required this.cover, required this.size});

  final ImageProvider? cover;

  /// The width and the height.
  final double size;

  @override
  Widget build(BuildContext context) {
    // The note keeps the size that it has in the Figma cover: 60 in 176.
    final note = size * 60 / _CoverStack.coverSize;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(8),
        boxShadow: AppShadows.liveCover,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: size,
          height: size,
          child: cover == null
              ? EventCoverPlaceholder(noteHeight: note)
              : AppImage(
                  image: cover!,
                  fit: BoxFit.cover,
                  // A cover that cannot be loaded is the same as no cover.
                  errorBuilder: (context, error, stackTrace) =>
                      EventCoverPlaceholder(noteHeight: note),
                ),
        ),
      ),
    );
  }
}

/// The disc: four circles on top of each other (176, 144, 96, 48 and a hole of 12).
class _Disc extends StatelessWidget {
  const _Disc();

  @override
  Widget build(BuildContext context) {
    Widget circle(double size, Color color, [Widget? child]) {
      return DecoratedBox(
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        child: SizedBox(
          width: size,
          height: size,
          child: child == null ? null : Center(child: child),
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: AppShadows.miniPlayer,
      ),
      child: circle(
        176,
        AppColors.backgroundPage,
        circle(
          144,
          AppColors.surfaceCard,
          circle(
            96,
            AppColors.backgroundPage,
            circle(
              48,
              AppColors.actionPrimary,
              circle(12, AppColors.backgroundPage),
            ),
          ),
        ),
      ),
    );
  }
}

/// The title and the artist: 4 under the stack, 72 high with an artist of two lines.
class _TrackInfo extends StatelessWidget {
  const _TrackInfo({required this.title, required this.artist});

  final String title;
  final String artist;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            // Plus Jakarta Sans SemiBold 18, a line of 24, tracking -0.09.
            style: AppText.title18.copyWith(
              height: 24 / 18,
              letterSpacing: -0.09,
            ),
          ),
          Text(
            artist,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            // Inter Regular 14, a line of 22, soft.
            style: AppText.body14.copyWith(color: AppColors.textSoft),
          ),
        ],
      ),
    );
  }
}

/// The progress line (8 high) and, 6 under it, the two times.
class _Progress extends StatelessWidget {
  const _Progress({
    required this.progress,
    required this.elapsed,
    required this.length,
  });

  final double progress;
  final String elapsed;
  final String length;

  @override
  Widget build(BuildContext context) {
    final time = AppText.body12.copyWith(
      color: AppColors.textSoft,
      letterSpacing: 0.12,
    );
    return Column(
      children: [
        SizedBox(
          height: 8,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: DecoratedBox(
              decoration: const BoxDecoration(color: AppColors.surfaceRaised),
              child: Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: progress.clamp(0, 1),
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.actionPrimary,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    // The handle of 12 is at the right end of the cyan part, and the
                    // line (8 high) cuts it, like in Figma.
                    child: OverflowBox(
                      alignment: Alignment.centerRight,
                      minWidth: 0,
                      maxWidth: 12,
                      minHeight: 0,
                      maxHeight: 12,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.actionPrimary,
                          shape: BoxShape.circle,
                          boxShadow: AppShadows.subtle,
                        ),
                        child: const SizedBox(width: 12, height: 12),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(elapsed, style: time),
            Text(length, style: time),
          ],
        ),
      ],
    );
  }
}

/// The heart (44) and the play button (48), on the right, in a row of 52 (4 above).
class _Buttons extends StatelessWidget {
  const _Buttons({
    required this.onHeart,
    required this.onPlay,
    required this.isPlaying,
    required this.isPreparing,
    required this.playButton,
    required this.isLive,
  });

  final VoidCallback? onHeart;
  final VoidCallback? onPlay;
  final bool isPlaying;
  final bool isPreparing;
  final bool playButton;
  final bool isLive;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: SizedBox(
        height: 48,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            // The badge of a live room: it is where the play button was, and it is not a button.
            if (isLive) ...[const LiveBadge(), const Spacer()],
            _Round(
              size: 44,
              color: AppColors.surfaceCard,
              label: 'Like the song',
              onPressed: onHeart,
              child: SvgPicture.asset(
                'assets/icons/heart_17.svg',
                width: 16.6667,
                height: 15.2917,
                colorFilter: const ColorFilter.mode(
                  AppColors.actionPrimary,
                  BlendMode.srcIn,
                ),
              ),
            ),
            if (playButton) const SizedBox(width: 8),
            if (playButton)
              _Round(
                size: 48,
                color: AppColors.actionPrimary,
                shadows: AppShadows.floating,
                label: isPlaying ? 'Pause' : 'Play',
                onPressed: onPlay,
                child: isPreparing
                    // Figma has no look for the wait: a small dark spinner where the icon
                    // is (the mini player does the same).
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.textOnPrimary,
                        ),
                      )
                    : SvgPicture.asset(
                        isPlaying
                            ? 'assets/icons/pause_14.svg'
                            : 'assets/icons/play_14.svg',
                        width: 14,
                        height: 14,
                        colorFilter: const ColorFilter.mode(
                          AppColors.textOnPrimary,
                          BlendMode.srcIn,
                        ),
                      ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A round button.
class _Round extends StatelessWidget {
  const _Round({
    required this.size,
    required this.color,
    required this.label,
    required this.onPressed,
    required this.child,
    this.shadows,
  });

  final double size;
  final Color color;
  final String label;
  final VoidCallback? onPressed;
  final Widget child;
  final List<BoxShadow>? shadows;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      enabled: true,
      label: label,
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: shadows),
          child: Material(
            color: color,
            shape: const CircleBorder(),
            child: InkWell(
              onTap: onPressed,
              customBorder: const CircleBorder(),
              child: SizedBox(
                width: size,
                height: size,
                child: Center(child: child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
