import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import 'live_badge.dart';
import 'track_artwork.dart';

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

  final String? artworkUrl;

  final double progress;

  final bool isPlaying;

  final bool isPreparing;

  final VoidCallback onPlayPause;

  final VoidCallback? onTap;

  final bool live;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Now playing: $title, $artist',
      button: onTap != null,
      onTapHint: onTap == null ? null : 'Open Now Playing',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(12),
          boxShadow: AppShadows.miniPlayer,
        ),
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

  static StrutStyle _fixedLine(TextStyle style) =>
      StrutStyle.fromTextStyle(style, forceStrutHeight: true);
}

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
