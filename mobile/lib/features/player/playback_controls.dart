import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../shared/widgets/live_badge.dart';

class PlaybackControls extends StatelessWidget {
  const PlaybackControls({
    super.key,
    required this.isPlaying,
    this.isPreparing = false,
    required this.onPlayPause,
    this.onShuffle,
    this.onPrevious,
    this.onNext,
    this.onRepeat,
    this.live = false,
  });

  final bool isPlaying;

  final bool isPreparing;

  final VoidCallback onPlayPause;

  final bool live;
  final VoidCallback? onShuffle;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final VoidCallback? onRepeat;

  @override
  Widget build(BuildContext context) {
    if (live) {
      return const SizedBox(height: 68, child: Center(child: LiveBadge()));
    }
    final buttons = <Widget>[
      if (onShuffle != null)
        _SideButton(
          label: 'Shuffle',
          icon: 'assets/icons/shuffle_13.svg',
          iconSize: const Size(13.3333, 13.3333),
          onPressed: onShuffle!,
        ),
      if (onPrevious != null)
        _StepButton(
          label: 'Previous song',
          icon: 'assets/icons/skip_back_13.svg',
          onPressed: onPrevious!,
        ),
      _PlayButton(
        isPlaying: isPlaying,
        isPreparing: isPreparing,
        onPressed: onPlayPause,
      ),
      if (onNext != null)
        _StepButton(
          label: 'Next song',
          icon: 'assets/icons/skip_forward_13.svg',
          onPressed: onNext!,
        ),
      if (onRepeat != null)
        _SideButton(
          label: 'Repeat',
          icon: 'assets/icons/repeat_15.svg',
          iconSize: const Size(15, 16.6667),
          onPressed: onRepeat!,
        ),
    ];

    return SizedBox(
      height: 68,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < buttons.length; i++) ...[
              if (i > 0) const SizedBox(width: 25.5),
              buttons[i],
            ],
          ],
        ),
      ),
    );
  }
}

class _SideButton extends StatelessWidget {
  const _SideButton({
    required this.label,
    required this.icon,
    required this.iconSize,
    required this.onPressed,
  });

  final String label;
  final String icon;
  final Size iconSize;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: true,
      label: label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 40,
            height: 40,
            child: Center(
              child: SvgPicture.asset(
                icon,
                width: iconSize.width,
                height: iconSize.height,
                colorFilter: const ColorFilter.mode(
                  AppColors.textSoft,
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final String icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: true,
      label: label,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfaceChip,
          shape: BoxShape.circle,
          boxShadow: AppShadows.subtle,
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
                child: SvgPicture.asset(
                  icon,
                  width: 13,
                  height: 12,
                  colorFilter: const ColorFilter.mode(
                    AppColors.textPrimary,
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

class _PlayButton extends StatelessWidget {
  const _PlayButton({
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
      button: true,
      enabled: true,
      label: isPreparing
          ? 'Loading preview'
          : (isPlaying ? 'Pause preview' : 'Play preview'),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.actionPrimary,
          shape: BoxShape.circle,
          boxShadow: AppShadows.largePlayGlow,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onPressed,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: 64,
              height: 64,
              child: Center(
                child: isPreparing
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppColors.textOnPrimary,
                        ),
                      )
                    : SvgPicture.asset(
                        isPlaying
                            ? 'assets/icons/pause_20.svg'
                            : 'assets/icons/play_20.svg',
                        width: 19.8333,
                        height: 19.8333,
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
