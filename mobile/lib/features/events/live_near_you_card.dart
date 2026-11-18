import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_image.dart';
import '../../shared/widgets/name_line.dart';
import '../../shared/widgets/person_avatar.dart';
import 'event_button.dart';
import 'event_cover_placeholder.dart';

/// The big card of *Live Near You*: a photo with the badge *Live now · 120 m away*,
/// the name of the event, who hosts it, the track that plays, and the buttons *Join
/// Room* and *Preview track*.
///
/// Figma: `1:551`, 350 x 382, the card color, corners of 16, the shadow of a raised
/// card. The photo is 176 high with a fade to the card color at the bottom, and the
/// content starts at y 160 (it goes 16 over the photo), with 16 around it and 16
/// between its blocks.
///
/// **Not drawn, because the API has nothing for them:** the badge *Lossless*, the
/// number of listeners (*34*), the second host (*& Marcus*), and the line *Playing on
/// Proximity Rig 02*. The block of the track is left out when [nowPlaying] is `null`.
///
/// **On a wide space** (a tablet, a computer: the card is [wideMinWidth] wide or more)
/// the card lies down (bonus VI.1): the photo on the left, with its fade towards the
/// texts, and the same texts and buttons on the right, in the middle of the height (a
/// very wide card puts the buttons on the right of the texts). A photo of 176 over a
/// card of 1000 would be a thin strip, and *Join Room* would be a bar across the
/// screen. The card decides this from its own width.
class LiveNearYouCard extends StatelessWidget {
  const LiveNearYouCard({
    super.key,
    this.cover,
    this.distance,
    required this.title,
    required this.hostName,
    this.hostAvatar,
    this.hostPremium = false,
    this.hostId,
    this.nowPlaying,
    this.onJoin,
    this.onPreview,
  });

  /// The photo on top. `null` draws a dark tile with a music note (an event has no
  /// picture in the backend).
  final ImageProvider? cover;

  /// How far the event is, already written for the user (`120 m`). `null` means that
  /// the app does not know (the badge then says only *Live now*).
  final String? distance;

  /// The name of the event.
  final String title;

  /// The name of the person who hosts it: *Maya Lin hosting*.
  final String hostName;

  /// The photo of the host. `null` shows the person on a dark disc.
  final ImageProvider? hostAvatar;

  /// `true` when the host is on the Premium offer (bonus VI.3): the ring around their picture.
  final bool hostPremium;

  /// The id of the host. With it the picture and the name open the profile of the host
  /// (mini phase 8.5); without it they are only a picture and words.
  final String? hostId;

  /// The track that plays (`Daylight — Harry Styles`). `null` hides the block.
  final String? nowPlaying;

  /// *Join Room*. `null` means that it does nothing yet.
  final VoidCallback? onJoin;

  /// The speaker button. `null` means that it does nothing yet.
  final VoidCallback? onPreview;

  /// From this width on the card lies down (see the class).
  static const double wideMinWidth = 600;

  /// The card that lies down: its smallest height, the part of its width that the
  /// photo takes (and the narrowest and widest photo), the space around the texts,
  /// the widest that the row of the buttons gets, and the narrowest that the texts
  /// get when the buttons stand on their right.
  static const double _wideMinHeight = 200;
  static const double _wideCoverShare = 0.4;
  static const double _wideCoverMinWidth = 240;
  static const double _wideCoverMaxWidth = 400;
  static const double _widePadding = 24;
  static const double _wideButtonsMaxWidth = 360;
  static const double _wideTextsMinWidth = 280;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final lying = constraints.hasBoundedWidth && width >= wideMinWidth;
        return DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderSubtle),
            boxShadow: AppShadows.miniPlayer,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: lying ? _lying(width) : _standing(),
          ),
        );
      },
    );
  }

  /// The card of Figma: the photo on top, the texts under it.
  Widget _standing() {
    return Stack(
      children: [
        Positioned(
          left: 0,
          top: 0,
          right: 0,
          height: 176,
          child: _Cover(cover: cover, distance: distance),
        ),
        // The content starts 16 pixels over the end of the photo.
        Padding(
          padding: const EdgeInsets.only(top: 160),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Heading(
                  title: title,
                  hostName: hostName,
                  hostAvatar: hostAvatar,
                  hostPremium: hostPremium,
                  hostId: hostId,
                ),
                if (nowPlaying != null) ...[
                  const SizedBox(height: 16),
                  _NowPlaying(track: nowPlaying!),
                ],
                const SizedBox(height: 16),
                _Buttons(onJoin: onJoin, onPreview: onPreview),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// The card that lies down, [width] wide: the photo on the left (as high as the
  /// card), the texts and the buttons on the right. The buttons are under the texts,
  /// or on their right when the card is very wide (alone on a big screen), so the
  /// card has no empty half.
  Widget _lying(double width) {
    final coverWidth = (width * _wideCoverShare).clamp(
      _wideCoverMinWidth,
      _wideCoverMaxWidth,
    );
    final room = width - coverWidth - 2 * _widePadding;
    final texts = [
      _Heading(
        title: title,
        hostName: hostName,
        hostAvatar: hostAvatar,
        hostPremium: hostPremium,
        hostId: hostId,
      ),
      if (nowPlaying != null) ...[
        const SizedBox(height: 16),
        _NowPlaying(track: nowPlaying!),
      ],
    ];
    final buttons = _Buttons(onJoin: onJoin, onPreview: onPreview);
    final Widget content;
    if (room >= _wideTextsMinWidth + _widePadding + _wideButtonsMaxWidth) {
      content = Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: texts,
            ),
          ),
          const SizedBox(width: _widePadding),
          SizedBox(width: _wideButtonsMaxWidth, child: buttons),
        ],
      );
    } else {
      content = Column(
        mainAxisSize: MainAxisSize.min,
        // A card higher than its texts keeps them in the middle.
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...texts,
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _wideButtonsMaxWidth),
              child: buttons,
            ),
          ),
        ],
      );
    }
    return Stack(
      children: [
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          width: coverWidth,
          child: _Cover(
            cover: cover,
            distance: distance,
            // The photo fades into the card on the side of the texts.
            fadeFrom: Alignment.centerRight,
            fadeTo: Alignment.centerLeft,
          ),
        ),
        Padding(
          padding: EdgeInsets.only(left: coverWidth),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _wideMinHeight),
            child: Padding(
              padding: const EdgeInsets.all(_widePadding),
              child: content,
            ),
          ),
        ),
      ],
    );
  }
}

/// The photo, the fade at its bottom and the badge on its top left.
class _Cover extends StatelessWidget {
  const _Cover({
    required this.cover,
    required this.distance,
    this.fadeFrom = Alignment.bottomCenter,
    this.fadeTo = Alignment.topCenter,
  });

  final ImageProvider? cover;
  final String? distance;

  /// Where the fade has the card color ([fadeFrom]) and where it is gone
  /// ([fadeTo]): from the bottom to the top in Figma, from the right to the left
  /// when the card lies down.
  final Alignment fadeFrom;
  final Alignment fadeTo;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (cover == null)
          const EventCoverPlaceholder(noteHeight: 60)
        else
          AppImage(image: cover!, fit: BoxFit.cover),
        // Figma: from the card color at the bottom, to nothing at the top, with 60 %
        // in the middle.
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: fadeFrom,
              end: fadeTo,
              colors: [
                AppColors.surfaceCard,
                AppColors.surfaceCard.withValues(alpha: 0.6),
                AppColors.surfaceCard.withValues(alpha: 0),
              ],
              stops: const [0, 0.5, 1],
            ),
          ),
        ),
        Positioned(left: 12, top: 12, child: _LiveBadge(distance: distance)),
      ],
    );
  }
}

/// *Live now · 120 m away*: a pill with a green dot and a green signal.
///
/// Figma: 10 on the sides, 4 above and below, 6 between the parts, the page color
/// and a very light shadow.
class _LiveBadge extends StatelessWidget {
  const _LiveBadge({required this.distance});

  final String? distance;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.backgroundPage,
        borderRadius: BorderRadius.circular(999),
        boxShadow: AppShadows.subtle,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 8,
              height: 8,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.statusSuccess,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              distance == null ? 'Live now' : 'Live now · $distance away',
              style: AppText.body12Medium.copyWith(
                height: 16 / 12,
                letterSpacing: 0.24,
              ),
            ),
            const SizedBox(width: 6),
            SvgPicture.asset(
              'assets/icons/signal_14.svg',
              width: 13.6667,
              height: 10.0625,
              colorFilter: const ColorFilter.mode(
                AppColors.statusSuccess,
                BlendMode.srcIn,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The name of the event, and the host with a small photo under it. 52 high.
class _Heading extends StatelessWidget {
  const _Heading({
    required this.title,
    required this.hostName,
    required this.hostAvatar,
    required this.hostPremium,
    required this.hostId,
  });

  final String title;
  final String hostName;
  final ImageProvider? hostAvatar;
  final bool hostPremium;
  final String? hostId;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          // Figma: Plus Jakarta Sans SemiBold 18, a line of 24.
          style: AppText.title18.copyWith(
            height: 24 / 18,
            letterSpacing: -0.09,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: AppShadows.subtle,
              ),
              child: PersonAvatar(
                name: hostName,
                size: 24,
                image: hostAvatar,
                userId: hostId,
                premium: hostPremium,
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: NameLine(
                name: hostName,
                after: ' hosting',
                userId: hostId,
                style: AppText.body12.copyWith(
                  color: AppColors.textSoft,
                  letterSpacing: 0.12,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The track that plays: a cyan note, its name, and three small bars on the right.
///
/// Figma: the chip color, corners of 12, 10 inside, a tile of 32 (cyan glow, corners
/// of 8) and 10 between the tile and the text.
class _NowPlaying extends StatelessWidget {
  const _NowPlaying({required this.track});

  final String track;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceChip,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.effectTealGlow,
                borderRadius: BorderRadius.circular(8),
              ),
              child: SizedBox(
                width: 32,
                height: 32,
                child: Center(
                  child: SvgPicture.asset(
                    'assets/icons/music_note_13.svg',
                    width: 9,
                    height: 13.5,
                    colorFilter: const ColorFilter.mode(
                      AppColors.actionPrimary,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                track,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body12Medium.copyWith(
                  height: 16 / 12,
                  letterSpacing: 0.24,
                ),
              ),
            ),
            const _Bars(),
          ],
        ),
      ),
    );
  }
}

/// The three bars that say "it plays": 4 wide, 12, 16 and 8 high, 2 apart, with 4
/// on each side.
class _Bars extends StatelessWidget {
  const _Bars();

  @override
  Widget build(BuildContext context) {
    Widget bar(double height) {
      return SizedBox(
        width: 4,
        height: height,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.actionPrimary,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
      );
    }

    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: SizedBox(
          height: 16,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              bar(12),
              const SizedBox(width: 2),
              bar(16),
              const SizedBox(width: 2),
              bar(8),
            ],
          ),
        ),
      ),
    );
  }
}

/// *Join Room* (as wide as the space) and the square speaker button, 8 apart. 4 more
/// above, like Figma.
class _Buttons extends StatelessWidget {
  const _Buttons({required this.onJoin, required this.onPreview});

  final VoidCallback? onJoin;
  final VoidCallback? onPreview;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Expanded(
            child: EventButton(
              label: 'Join Room',
              onPressed: onJoin ?? () {},
              height: 48,
              background: AppColors.actionPrimary,
              foreground: AppColors.textOnPrimary,
              // Figma: Inter SemiBold 14, a line of 20, tracking 0.14.
              textStyle: AppText.body14SemiBold.copyWith(
                height: 20 / 14,
                letterSpacing: 0.14,
              ),
              iconAsset: 'assets/icons/join_room_17.svg',
              iconSize: const Size(16.6667, 10),
              gap: 8,
              shadows: AppShadows.floating,
            ),
          ),
          const SizedBox(width: 8),
          _PreviewButton(onPressed: onPreview ?? () {}),
        ],
      ),
    );
  }
}

class _PreviewButton extends StatelessWidget {
  const _PreviewButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(12);
    return Semantics(
      container: true,
      button: true,
      enabled: true,
      label: 'Preview track',
      child: ExcludeSemantics(
        child: Material(
          color: AppColors.surfaceChip,
          borderRadius: borderRadius,
          child: InkWell(
            onTap: onPressed,
            borderRadius: borderRadius,
            child: SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: SvgPicture.asset(
                  'assets/icons/speaker_15.svg',
                  width: 15,
                  height: 14.5833,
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
