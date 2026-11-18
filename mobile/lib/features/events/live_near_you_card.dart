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

  final ImageProvider? cover;

  final String? distance;

  final String title;

  final String hostName;

  final ImageProvider? hostAvatar;

  final bool hostPremium;

  final String? hostId;

  final String? nowPlaying;

  final VoidCallback? onJoin;

  final VoidCallback? onPreview;

  static const double wideMinWidth = 600;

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

class _Cover extends StatelessWidget {
  const _Cover({
    required this.cover,
    required this.distance,
    this.fadeFrom = Alignment.bottomCenter,
    this.fadeTo = Alignment.topCenter,
  });

  final ImageProvider? cover;
  final String? distance;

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
