import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/track_artwork.dart';
import 'playback_controls.dart';
import 'playback_timeline.dart';
import 'room_context_bar.dart';
import 'up_next_card.dart';

/// The Now Playing page: the header, the room, a big cover, the song, the progress
/// line, the player buttons, and the actions around them.
///
/// Figma: the frame "Music Room — Now Playing" (`1:1906`, 390 wide). It only draws:
/// the page that owns it gives it the numbers and what each button does.
///
/// **A part is drawn only when it is given** (a button with no `onXxx`, a card with no
/// data are not there), so the page shows what the app has. Figma also has a pill of
/// skip votes, the tags *Master Lossless* and *Proximity Rig*, a chip *Vinyl Groove* on
/// the cover, the word *Synchronized* and the output device: the API has nothing for
/// them, so they are never drawn.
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
    this.onShare,
    this.upNext,
    this.onViewQueue,
    this.onSuggest,
  });

  final String title;
  final String artist;

  /// The address of the cover, or `null` for the music note.
  final String? artworkUrl;

  /// How far the preview is, and how long it is.
  final Duration position;
  final Duration duration;

  /// `true`: the sound plays. `isPreparing`: the preview is being fetched.
  final bool isPlaying;
  final bool isPreparing;

  /// The arrow of the header (it closes the page), and the round profile button.
  /// `onProfile: null` leaves that place empty.
  final VoidCallback onClose;
  final VoidCallback? onProfile;

  final VoidCallback onPlayPause;

  /// What a tap or a drag on the progress line does, with the place that the user
  /// chose. `null` makes the line only show.
  final ValueChanged<Duration>? onSeek;

  /// The room that plays, or `null`: no bar under the header.
  final NowPlayingRoom? room;

  /// The heart next to the title (a vote for the song in an event).
  final VoidCallback? onVote;

  /// The queue buttons of the player row.
  final VoidCallback? onShuffle;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final VoidCallback? onRepeat;

  /// *Save to Crate* and *Share Session*.
  final VoidCallback? onSave;
  final VoidCallback? onShare;

  /// The card *Up next in queue*, and what its link does.
  final NowPlayingNext? upNext;
  final VoidCallback? onViewQueue;

  /// *Suggest a Track for Room*.
  final VoidCallback? onSuggest;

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
      if (onShare != null)
        _ActionButton(
          label: 'Share Session',
          icon: 'assets/icons/share_12.svg',
          iconSize: const Size(12, 15.75),
          iconColor: AppColors.actionPrimary,
          onPressed: onShare!,
        ),
    ];

    return ColoredBox(
      color: AppColors.backgroundPage,
      child: Stack(
        children: [
          Positioned.fill(
            child: SingleChildScrollView(
              // The header covers the top 64 (and the notch): the page starts under it.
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
                  _TitleRow(title: title, artist: artist, onVote: onVote),
                  const SizedBox(height: 16),
                  PlaybackTimeline(
                    position: position,
                    duration: duration,
                    onSeek: onSeek,
                  ),
                  const SizedBox(height: 16),
                  PlaybackControls(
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
                ],
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _Header(onClose: onClose, onProfile: onProfile),
          ),
        ],
      ),
    );
  }
}

/// The header: 64 high (and the notch), the page color at 85% over a blur, a shadow
/// under it. The page scrolls under it. Figma: `1:2080`.
class _Header extends StatelessWidget {
  const _Header({required this.onClose, required this.onProfile});

  final VoidCallback onClose;
  final VoidCallback? onProfile;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      // The shadow is outside of the clip below, so the clip does not cut it.
      decoration: BoxDecoration(boxShadow: AppShadows.playerHeader),
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: ColoredBox(
            color: AppColors.backgroundPage.withValues(alpha: 0.85),
            child: SafeArea(
              bottom: false,
              child: AppTopBar(
                title: 'Now Playing',
                // Figma: Plus Jakarta Sans SemiBold 18, a line of 24, spacing -0.09.
                titleStyle: AppText.title18.copyWith(
                  height: 24 / 18,
                  letterSpacing: -0.09,
                ),
                // The arrow points down: the page goes back down to where it came from.
                backIconAsset: 'assets/icons/chevron_down.svg',
                backLabel: 'Close',
                onBack: onClose,
                trailing: onProfile == null
                    ? null
                    : TopBarProfileButton(onPressed: onProfile!),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The big cover in its frame. Figma: `1:1989`, 310 square, the chip color, corners of
/// 16, 4 inside, a deep shadow; the picture is 302 with corners of 12. 4 over it and 8
/// under it.
class _Cover extends StatelessWidget {
  const _Cover({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: Center(
        child: ExcludeSemantics(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surfaceChip,
              borderRadius: BorderRadius.circular(16),
              boxShadow: AppShadows.coverCard,
            ),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: TrackArtwork(url: url, size: 302, radius: 12),
            ),
          ),
        ),
      ),
    );
  }
}

/// The title and the artist on the left, the heart on the right. Figma: `1:1943`.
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
                // Figma: Plus Jakarta Sans SemiBold 22, a line of 30, spacing -0.55.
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
          // 4 under the top, 4 from the title.
          Padding(
            padding: const EdgeInsets.only(left: 8, top: 4),
            child: _HeartButton(onPressed: onVote!),
          ),
      ],
    );
  }
}

/// The heart: 40 round, the chip color, a cyan heart of 17.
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

/// A button with an icon and a word: *Save to Crate*, *Share Session* (44 high, the
/// text field color) and *Suggest a Track for Room* (48 high, the chip color, the width
/// of the page). Figma: Inter Semi Bold 14 with a line of 20 and spacing 0.14; 24 on
/// the sides, 8 between the icon and the word, corners of 12.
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
