import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_image.dart';
import '../../shared/widgets/live_badge.dart';
import 'event_cover_placeholder.dart';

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

  static const double sideMinWidth = 520;

  static const double shortCoverSize = 120;

  final String title;
  final String artist;

  final ImageProvider? cover;

  final double progress;

  final String elapsed;
  final String length;

  final bool isPlaying;

  final bool isPreparing;

  final VoidCallback? onHeart;

  final VoidCallback? onPlay;

  final bool playButton;

  final bool isLive;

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

  Widget _sideContent() {
    return Row(
      children: [
        if (short)
          _Cover(cover: cover, size: shortCoverSize)
        else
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

  static const double _sideGap = 24;

  static const double _shortGap = 8;
}

enum _GlowColor { cyan, blue }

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
            color: color == _GlowColor.cyan
                ? AppColors.surfaceTealTint
                : AppColors.textWarning.withValues(alpha: 0.10),
          ),
        ),
      ),
    );
  }
}

class _CoverStack extends StatelessWidget {
  const _CoverStack({required this.cover, required this.left, this.width});

  final ImageProvider? cover;
  final double left;
  final double? width;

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

class _Cover extends StatelessWidget {
  const _Cover({required this.cover, required this.size});

  final ImageProvider? cover;

  final double size;

  @override
  Widget build(BuildContext context) {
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
                  errorBuilder: (context, error, stackTrace) =>
                      EventCoverPlaceholder(noteHeight: note),
                ),
        ),
      ),
    );
  }
}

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
            style: AppText.title18.copyWith(
              height: 24 / 18,
              letterSpacing: -0.09,
            ),
          ),
          Text(
            artist,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppText.body14.copyWith(color: AppColors.textSoft),
          ),
        ],
      ),
    );
  }
}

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
