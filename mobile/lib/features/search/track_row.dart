import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../core/format/duration_text.dart';
import '../../data/track.dart';
import '../../shared/widgets/small_pill_button.dart';
import '../../shared/widgets/track_artwork.dart';

/// A song in the results of the track search: the cover, the title, the artist and
/// the album, the length, and on the right the play button of the preview and
/// *Add* (or *Added* when the song is already in the queue).
///
/// Figma: the List row of `17:49452`: 350 wide, the text field color, corners of
/// 12, 12 inside. The cover is 48. The texts are 192 wide and 4 apart (the title
/// Inter Semi Bold 14 with a line of 22, the artist and the album Body/12 in soft,
/// the length Body/12 in soft); a long title or album goes to a second line, so the
/// row is 90 to 112 high. The right column is 62 wide: the play button (36, round,
/// the chip color, a cyan triangle), 8, and the button or the pill.
///
/// A song with no preview (`onPlay: null`) has a pale play button.
class TrackRow extends StatelessWidget {
  const TrackRow({
    super.key,
    required this.track,
    this.isAdded = false,
    this.isAdding = false,
    this.isPlaying = false,
    this.isPreparing = false,
    this.onPlay,
    this.onAdd,
  });

  final Track track;

  /// `true`: the song is in the queue already. The row says *Added* and has no
  /// *Add* button.
  final bool isAdded;

  /// `true`: the backend is adding the song right now, so *Add* is pale until it
  /// answers (a second tap would add the song twice).
  final bool isAdding;

  /// `true`: the preview of this song plays. The button shows a pause icon.
  final bool isPlaying;

  /// `true`: the preview of this song is being fetched. The button shows a small
  /// spinner.
  final bool isPreparing;

  /// What the play button does (play, or pause when [isPlaying]). `null` makes it
  /// pale (the song has no preview).
  final VoidCallback? onPlay;

  /// What *Add* does.
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final length = durationText(track.durationSec);
    return Semantics(
      label:
          '${track.title}, ${track.artistAndAlbum}, $length'
          '${isAdded ? ', Added' : ''}',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfaceTextField,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ExcludeSemantics(child: TrackArtwork(url: track.artworkUrl)),
              const SizedBox(width: 12),
              Expanded(
                child: ExcludeSemantics(
                  child: Column(
                    // Only as high as the 3 texts need.
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Figma: Body/14/Semi Bold with a line of 22.
                      Text(
                        track.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body14SemiBold,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        track.artistAndAlbum,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body12.copyWith(
                          color: AppColors.textSoft,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        length,
                        style: AppText.body12.copyWith(
                          color: AppColors.textSoft,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 62,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _PlayButton(
                      title: track.title,
                      isPlaying: isPlaying,
                      isPreparing: isPreparing,
                      onPressed: onPlay,
                    ),
                    const SizedBox(height: 8),
                    if (isAdded)
                      // The row says it (see its label): the pill is for the eyes.
                      const ExcludeSemantics(child: _AddedPill())
                    else
                      // Its own stop (a lone button would merge into the row).
                      Semantics(
                        container: true,
                        child: SmallPillButton(
                          label: 'Add',
                          kind: SmallPillKind.outline,
                          onPressed: isAdding ? null : onAdd,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The round button that plays the preview: 36 pixels, the chip color, a cyan
/// triangle of 16.
class _PlayButton extends StatelessWidget {
  const _PlayButton({
    required this.title,
    required this.isPlaying,
    required this.isPreparing,
    required this.onPressed,
  });

  final String title;
  final bool isPlaying;
  final bool isPreparing;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      // Its own stop (not a part of the row).
      container: true,
      button: true,
      enabled: onPressed != null,
      label: isPreparing
          ? 'Loading preview of $title'
          : (isPlaying ? 'Pause preview of $title' : 'Play preview of $title'),
      child: Opacity(
        opacity: onPressed == null ? 0.4 : 1,
        child: Material(
          color: AppColors.surfaceChip,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onPressed,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: 36,
              height: 36,
              child: Center(
                child: isPreparing
                    // Figma has no look for the wait: a small cyan spinner where
                    // the triangle is.
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.accentCyan,
                        ),
                      )
                    : SvgPicture.asset(
                        isPlaying
                            ? 'assets/icons/pause_16.svg'
                            : 'assets/icons/play_16.svg',
                        width: 16,
                        height: 16,
                        colorFilter: const ColorFilter.mode(
                          AppColors.accentCyan,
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

/// *Added* with a green check: what a song in the queue says in place of the
/// button. Figma: a check of 12, 3, the text (Body/12/Medium, a line of 15).
class _AddedPill extends StatelessWidget {
  const _AddedPill();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SvgPicture.asset(
          'assets/icons/check.svg',
          width: 12,
          height: 12,
          colorFilter: const ColorFilter.mode(
            AppColors.statusSuccess,
            BlendMode.srcIn,
          ),
        ),
        const SizedBox(width: 3),
        Text(
          'Added',
          style: AppText.body12Medium.copyWith(
            height: 15 / 12,
            color: AppColors.statusSuccess,
          ),
        ),
      ],
    );
  }
}
