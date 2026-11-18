import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../core/format/duration_text.dart';
import '../../data/track.dart';
import '../../shared/widgets/small_pill_button.dart';
import '../../shared/widgets/track_artwork.dart';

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

  final bool isAdded;

  final bool isAdding;

  final bool isPlaying;

  final bool isPreparing;

  final VoidCallback? onPlay;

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
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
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
                      const ExcludeSemantics(child: _AddedPill())
                    else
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
