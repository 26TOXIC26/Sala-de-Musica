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
///
/// **It follows the size of its space** (bonus VI.1; the page is not a tab, so that
/// space is the window):
/// - a phone (under 600 wide): the Figma column;
/// - a tablet held upright: the same column in the middle, at most
///   [AppLayout.formMaxWidth] wide, with a bigger cover;
/// - a big tablet or a computer, and a phone held sideways: the cover on the left and
///   the song with its buttons beside it, both in the middle of the height, so the
///   play button is always in the window.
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

  /// The height of the frosted header (under the notch).
  static const double _barHeight = 64;

  /// The frame of the cover in the column of a tablet: at most 408 (a picture of
  /// 400), and at least 160. On a low window the cover shrinks down to that, so the
  /// play button is in sight from 480 high, where the window stops being a low one.
  /// On a computer the cover is at most [_panesMaxFrame] beside the song. The covers
  /// of Deezer are 250 pixels: a bigger cover would only be more blurry.
  static const double _columnMaxFrame = 408;
  static const double _columnMinFrame = 160;
  static const double _panesMaxFrame = 480;

  /// What the column of a tablet keeps in the window under its cover, so the play
  /// button is not pushed out of a low window: the header, the gaps, a title of one
  /// line, the progress line and the buttons (304), and 24 of air.
  static const double _columnBelowCover = 328;

  /// The width of the song beside the cover (on a computer, [WindowSize.large]:
  /// [_largePaneWidth]), and the narrowest that it gets on a phone held sideways:
  /// the row of five player buttons needs 350.
  static const double _paneWidth = 400;
  static const double _largePaneWidth = 440;
  static const double _minPaneWidth = 360;

  /// The space between the cover and the song, and the space above and under them,
  /// on a tall window; a low window (a phone held sideways) has less of both.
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
      if (onShare != null)
        _ActionButton(
          label: 'Share Session',
          icon: 'assets/icons/share_12.svg',
          iconSize: const Size(12, 15.75),
          iconColor: AppColors.actionPrimary,
          onPressed: onShare!,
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

  /// A phone: the Figma column, which scrolls under the header.
  Widget _phone(EdgeInsets inset, List<Widget> actions) {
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

  /// A tablet held upright: the column of the phone in the middle of the window,
  /// with a cover that grows as far as the column and the height allow.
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
              // The scroll view keeps the whole width (the wheel of the mouse works
              // on the sides too); the column is in its middle.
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

  /// A big tablet or a computer, and a phone held sideways: the cover on the left
  /// and the song with its buttons on the right, side by side in the middle of the
  /// window. The song scrolls by itself when the window is too low for it (the
  /// buttons come first, so the play button stays in sight).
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
    // The height under the header that the cover and the song share.
    final height = math.max(
      0.0,
      size.height - inset.vertical - _barHeight - 2 * margin,
    );
    // The cover is square: as high as the space (at most [_panesMaxFrame]), but it
    // leaves the song its width (a phone held sideways lets the song shrink to
    // [_minPaneWidth], the cover takes the rest).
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
              // It scrolls under the header, like the page of a phone.
              padding: EdgeInsets.only(
                top: inset.top + _barHeight + margin,
                bottom: inset.bottom + margin,
              ),
              child: ConstrainedBox(
                // In the middle of the height when it is lower than the window.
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
            // The arrow and the profile button stand at the edges of the two parts.
            child: _topBar(contentMaxWidth: group),
          ),
        ],
      ),
    );
  }

  /// The song and what comes under it: the title, the progress line, the player
  /// buttons, *Save* and *Share*, the next song and *Suggest*, with the gaps of
  /// Figma.
  List<Widget> _songParts(List<Widget> actions) {
    return [
      _TitleRow(title: title, artist: artist, onVote: onVote),
      const SizedBox(height: 16),
      PlaybackTimeline(position: position, duration: duration, onSeek: onSeek),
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
    ];
  }

  /// The frosted header. [contentMaxWidth]: the width of the content on a wide
  /// window (`null` on a phone).
  Widget _topBar({double? contentMaxWidth}) {
    return FrostedTopBar(
      title: 'Now Playing',
      onClose: onClose,
      onProfile: onProfile,
      contentMaxWidth: contentMaxWidth,
    );
  }
}

/// The big cover in its frame, in the column. Figma: `1:1989`, 310 square, the
/// picture is 302 ([size]; a tablet makes it bigger). 4 over it and 8 under it.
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

/// The frame of the big cover: the chip color, corners of 16, [padding] inside, a
/// deep shadow; the picture is [size] square with corners of 12.
class _CoverFrame extends StatelessWidget {
  const _CoverFrame({required this.url, required this.size});

  final String? url;
  final double size;

  /// The room between the frame and the picture.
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
