import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_layout.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/frosted_top_bar.dart';
import '../../shared/widgets/track_artwork.dart';
import 'playback_controls.dart';
import 'playback_timeline.dart';
import 'room_context_bar.dart';
import 'up_next_card.dart';

class NowPlayingView extends StatelessWidget {
  const NowPlayingView({
    super.key,
    required this.title,
    required this.artist,
    this.artworkUrl,
    required this.position,
    required this.duration,
    required this.isPlaying,
    this.isPreparing = false,
    required this.onClose,
    this.onProfile,
    required this.onPlayPause,
    this.onSeek,
    this.room,
    this.onVote,
    this.onShuffle,
    this.onPrevious,
    this.onNext,
    this.onRepeat,
    this.onSave,
    this.upNext,
    this.onViewQueue,
    this.onSuggest,
    this.live = false,
  });

  final String title;
  final String artist;

  final String? artworkUrl;

  final Duration position;
  final Duration duration;

  final bool isPlaying;
  final bool isPreparing;

  final VoidCallback onClose;
  final VoidCallback? onProfile;

  final VoidCallback onPlayPause;

  final bool live;

  final ValueChanged<Duration>? onSeek;

  final NowPlayingRoom? room;

  final VoidCallback? onVote;

  final VoidCallback? onShuffle;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final VoidCallback? onRepeat;

  final VoidCallback? onSave;

  final NowPlayingNext? upNext;
  final VoidCallback? onViewQueue;

  final VoidCallback? onSuggest;

  static const double _barHeight = 64;

  static const double _columnMaxFrame = 408;
  static const double _columnMinFrame = 160;
  static const double _panesMaxFrame = 480;

  static const double _columnBelowCover = 328;

  static const double _paneWidth = 400;
  static const double _largePaneWidth = 440;
  static const double _minPaneWidth = 360;

  static const double _paneGap = 48;
  static const double _paneMargin = 24;
  static const double _shortPaneMargin = 16;

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context);
    final actions = [
      if (onSave != null)
        _ActionButton(
          label: 'Save to Crate',
          icon: 'assets/icons/list_plus_14.svg',
          iconSize: const Size(14.25, 10.5),
          iconColor: AppColors.statusWarning,
          onPressed: onSave!,
        ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        if (WindowSize.forWidth(size.width).isCompact) {
          return _phone(inset, actions);
        }
        if (!AppLayout.isShort(size.height) &&
            size.width < AppLayout.expandedWidth) {
          return _column(size, inset, actions);
        }
        return _panes(size, inset, actions);
      },
    );
  }

  Widget _phone(EdgeInsets inset, List<Widget> actions) {
    return ColoredBox(
      color: AppColors.backgroundPage,
      child: Stack(
        children: [
          Positioned.fill(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                20,
                inset.top + 64,
                20,
                inset.bottom + 24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (room != null) RoomContextBar(room: room!),
                  const SizedBox(height: 16),
                  _Cover(url: artworkUrl),
                  const SizedBox(height: 16),
                  ..._songParts(actions),
                ],
              ),
            ),
          ),
          Positioned(top: 0, left: 0, right: 0, child: _topBar()),
        ],
      ),
    );
  }

  Widget _column(Size size, EdgeInsets inset, List<Widget> actions) {
    final usable = size.width - inset.left - inset.right;
    final side = AppLayout.sideInset(usable, maxWidth: AppLayout.formMaxWidth);
    final frame = math.max(
      _columnMinFrame,
      math.min(
        math.min(usable - 2 * side, _columnMaxFrame),
        size.height - inset.vertical - _columnBelowCover,
      ),
    );
    return ColoredBox(
      color: AppColors.backgroundPage,
      child: Stack(
        children: [
          Positioned.fill(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                inset.left + side,
                inset.top + _barHeight,
                inset.right + side,
                inset.bottom + 24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (room != null) RoomContextBar(room: room!),
                  const SizedBox(height: 16),
                  _Cover(
                    url: artworkUrl,
                    size: frame - 2 * _CoverFrame.padding,
                  ),
                  const SizedBox(height: 16),
                  ..._songParts(actions),
                ],
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _topBar(contentMaxWidth: AppLayout.formMaxWidth),
          ),
        ],
      ),
    );
  }

  Widget _panes(Size size, EdgeInsets inset, List<Widget> actions) {
    final short = AppLayout.isShort(size.height);
    final usable = size.width - inset.left - inset.right;
    final windowSize = WindowSize.forWidth(usable);
    final width = usable - 2 * AppLayout.pagePadding(windowSize);
    final gap = short ? AppLayout.columnGap : _paneGap;
    final margin = short ? _shortPaneMargin : _paneMargin;
    final widestPane = windowSize == WindowSize.large
        ? _largePaneWidth
        : _paneWidth;
    final height = math.max(
      0.0,
      size.height - inset.vertical - _barHeight - 2 * margin,
    );
    final frame = math.max(
      2 * _CoverFrame.padding,
      math.min(
        math.min(_panesMaxFrame, height),
        width - gap - (short ? _minPaneWidth : widestPane),
      ),
    );
    final pane = math.min(widestPane, width - gap - frame);
    final group = frame + gap + pane;
    final left = inset.left + (usable - group) / 2;
    return ColoredBox(
      color: AppColors.backgroundPage,
      child: Stack(
        children: [
          Positioned(
            left: left,
            width: frame,
            top: inset.top + _barHeight,
            bottom: inset.bottom,
            child: Center(
              child: ExcludeSemantics(
                child: _CoverFrame(
                  url: artworkUrl,
                  size: frame - 2 * _CoverFrame.padding,
                ),
              ),
            ),
          ),
          Positioned(
            left: left + frame + gap,
            width: pane,
            top: 0,
            bottom: 0,
            child: SingleChildScrollView(
              padding: EdgeInsets.only(
                top: inset.top + _barHeight + margin,
                bottom: inset.bottom + margin,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: height),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (room != null) ...[
                      RoomContextBar(room: room!),
                      const SizedBox(height: 16),
                    ],
                    ..._songParts(actions),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _topBar(contentMaxWidth: group),
          ),
        ],
      ),
    );
  }

  List<Widget> _songParts(List<Widget> actions) {
    return [
      _TitleRow(title: title, artist: artist, onVote: onVote),
      const SizedBox(height: 16),
      PlaybackTimeline(position: position, duration: duration, onSeek: onSeek),
      const SizedBox(height: 16),
      PlaybackControls(
        live: live,
        isPlaying: isPlaying,
        isPreparing: isPreparing,
        onPlayPause: onPlayPause,
        onShuffle: onShuffle,
        onPrevious: onPrevious,
        onNext: onNext,
        onRepeat: onRepeat,
      ),
      if (actions.isNotEmpty) ...[
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < actions.length; i++) ...[
                  if (i > 0) const SizedBox(width: 16),
                  actions[i],
                ],
              ],
            ),
          ),
        ),
      ],
      if (upNext != null) ...[
        const SizedBox(height: 16),
        UpNextCard(next: upNext!, onViewQueue: onViewQueue),
      ],
      if (onSuggest != null) ...[
        const SizedBox(height: 16),
        _ActionButton(
          label: 'Suggest a Track for Room',
          icon: 'assets/icons/list_music_14.svg',
          iconSize: const Size(14.25, 10.5),
          iconColor: AppColors.actionPrimary,
          textColor: AppColors.actionPrimary,
          background: AppColors.surfaceChip,
          height: 48,
          onPressed: onSuggest!,
        ),
      ],
    ];
  }

  Widget _topBar({double? contentMaxWidth}) {
    return FrostedTopBar(
      title: 'Now Playing',
      onClose: onClose,
      onProfile: onProfile,
      contentMaxWidth: contentMaxWidth,
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.url, this.size = 302});

  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: Center(
        child: ExcludeSemantics(
          child: _CoverFrame(url: url, size: size),
        ),
      ),
    );
  }
}

class _CoverFrame extends StatelessWidget {
  const _CoverFrame({required this.url, required this.size});

  final String? url;
  final double size;

  static const double padding = 4;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceChip,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppShadows.coverCard,
      ),
      child: Padding(
        padding: const EdgeInsets.all(padding),
        child: TrackArtwork(url: url, size: size, radius: 12),
      ),
    );
  }
}

class _TitleRow extends StatelessWidget {
  const _TitleRow({
    required this.title,
    required this.artist,
    required this.onVote,
  });

  final String title;
  final String artist;
  final VoidCallback? onVote;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.title22.copyWith(
                  height: 30 / 22,
                  letterSpacing: -0.55,
                ),
              ),
              Text(
                artist,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body16.copyWith(color: AppColors.textSoft),
              ),
            ],
          ),
        ),
        if (onVote != null)
          Padding(
            padding: const EdgeInsets.only(left: 8, top: 4),
            child: _HeartButton(onPressed: onVote!),
          ),
      ],
    );
  }
}

class _HeartButton extends StatelessWidget {
  const _HeartButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: true,
      label: 'Vote for this song',
      child: Material(
        color: AppColors.surfaceChip,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 40,
            height: 40,
            child: Center(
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
          ),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.iconSize,
    required this.iconColor,
    required this.onPressed,
    this.textColor = AppColors.textPrimary,
    this.background = AppColors.surfaceTextField,
    this.height = 44,
  });

  final String label;
  final String icon;
  final Size iconSize;
  final Color iconColor;
  final Color textColor;
  final Color background;
  final double height;

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: true,
      label: label,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(12),
          child: ExcludeSemantics(
            child: SizedBox(
              height: height,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SvgPicture.asset(
                      icon,
                      width: iconSize.width,
                      height: iconSize.height,
                      colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body14SemiBold.copyWith(
                          color: textColor,
                          height: 20 / 14,
                          letterSpacing: 0.14,
                        ),
                      ),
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
