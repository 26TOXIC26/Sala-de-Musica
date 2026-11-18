import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import 'live_badge.dart';
import 'track_artwork.dart';

/// The small card that shows the song that plays: the cover, the title and the
/// artist, a thin line that shows how far the preview is, and the round button
/// that plays or pauses.
///
/// Figma: the card of the bottom bar of the frame "Music Room — Home & Discovery"
/// (`1:1058`): 350 x 64, the card color, corners of 12, 8 inside, 16 between the
/// parts. The cover is 44 (corners of 8). The title is Inter Semi Bold 14 with a
/// line of 20, the artist Inter Regular 12 with a line of 18, and under them a line
/// of 4 (the raised color, cyan for the part that is played). The round button is
/// 44, cyan, with a dark pause icon of 14.
///
/// Figma also has a *Vote* thumb on the right. It is not drawn: a vote needs an
/// event, and a preview that plays has none.
///
/// This widget only draws. The player ([MiniPlayerBar]) gives it the numbers and what
/// the taps do.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({
    super.key,
    required this.title,
    required this.artist,
    this.artworkUrl,
    this.progress = 0,
    this.isPlaying = false,
    this.isPreparing = false,
    required this.onPlayPause,
    this.onTap,
    this.live = false,
  });

  final String title;
  final String artist;

  /// The address of the cover, or `null` for the music note.
  final String? artworkUrl;

  /// How much of the preview was played, from 0 to 1. A number outside of that
  /// is cut to it.
  final double progress;

  /// `true`: the preview plays, so the button shows *pause*.
  final bool isPlaying;

  /// `true`: the preview is being fetched, so the button shows a small spinner.
  final bool isPreparing;

  /// What the round button does.
  final VoidCallback onPlayPause;

  /// What a tap on the card (not on the round button) does: it opens Now Playing.
  /// `null` makes the card only show.
  final VoidCallback? onTap;

  /// `true`: the song is the one of a live room, which nobody can stop: the badge *LIVE* is shown instead of
  /// the round button.
  final bool live;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      // What a screen reader says for the card ("Now playing: Sunset Flight, Arlo
      // Parks"). The round button is its own stop, so it is not read as a part of
      // the card.
      label: 'Now playing: $title, $artist',
      // With [onTap] the whole card is a button that opens the player.
      button: onTap != null,
      onTapHint: onTap == null ? null : 'Open Now Playing',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(12),
          boxShadow: AppShadows.miniPlayer,
        ),
        // `Material` is here so the card can show a touch effect on its color.
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              height: 64,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  children: [
                    ExcludeSemantics(
                      child: TrackArtwork(url: artworkUrl, size: 44),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ExcludeSemantics(
                        child: _Texts(
                          title: title,
                          artist: artist,
                          progress: progress,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    if (live)
                      const LiveBadge()
                    else
                      _PlayPauseButton(
                        isPlaying: isPlaying,
                        isPreparing: isPreparing,
                        onPressed: onPlayPause,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The title, the artist and the line of the progress: 48 high together.
class _Texts extends StatelessWidget {
  const _Texts({
    required this.title,
    required this.artist,
    required this.progress,
  });

  final String title;
  final String artist;
  final double progress;

  @override
  Widget build(BuildContext context) {
    // Figma: a line of 20 and a letter spacing of 0.14 (the text style
    // *Body/14/Semi Bold* has a line of 22).
    final titleStyle = AppText.body14SemiBold.copyWith(
      height: 20 / 14,
      letterSpacing: 0.14,
    );
    final artistStyle = AppText.body12.copyWith(
      color: AppColors.textSoft,
      letterSpacing: 0.12,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: titleStyle,
          strutStyle: _fixedLine(titleStyle),
        ),
        // The artist has a line of 18 and 6 free under it.
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            artist,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: artistStyle,
            strutStyle: _fixedLine(artistStyle),
          ),
        ),
        _ProgressLine(progress: progress),
      ],
    );
  }

  /// A line that is as high as [style] says, whatever the letters are.
  ///
  /// The card is 64 high and the three parts fill its 48 exactly. A title or an
  /// artist in Arabic is drawn with another font of the phone (Inter has no Arabic
  /// letters), and that font makes the line 1 pixel higher: the card overflowed.
  /// A forced strut keeps every line at the height of Figma.
  static StrutStyle _fixedLine(TextStyle style) =>
      StrutStyle.fromTextStyle(style, forceStrutHeight: true);
}

/// The line of 4 that shows how much of the preview was played.
class _ProgressLine extends StatelessWidget {
  const _ProgressLine({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: ColoredBox(
        color: AppColors.surfaceRaised,
        child: SizedBox(
          height: 4,
          width: double.infinity,
          child: Align(
            alignment: Alignment.centerLeft,
            // A share of the width, from 0 to 1.
            child: FractionallySizedBox(
              widthFactor: progress.clamp(0.0, 1.0),
              heightFactor: 1,
              child: const ColoredBox(color: AppColors.actionPrimary),
            ),
          ),
        ),
      ),
    );
  }
}

/// The round cyan button: 44, a dark icon of 14, and a cyan glow under it.
class _PlayPauseButton extends StatelessWidget {
  const _PlayPauseButton({
    required this.isPlaying,
    required this.isPreparing,
    required this.onPressed,
  });

  final bool isPlaying;
  final bool isPreparing;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      // Its own stop, or it would merge into the card (rule 18 of plan 4.4).
      container: true,
      button: true,
      enabled: true,
      label: isPreparing
          ? 'Loading preview'
          : (isPlaying ? 'Pause preview' : 'Play preview'),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.actionPrimary,
          shape: BoxShape.circle,
          boxShadow: AppShadows.playButtonGlow,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onPressed,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: 44,
              height: 44,
              child: Center(
                child: isPreparing
                    // Figma has no look for the wait: a small dark spinner where
                    // the icon is.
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
            ),
          ),
        ),
      ),
    );
  }
}
