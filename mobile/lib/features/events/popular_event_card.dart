import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_image.dart';
import '../../shared/widgets/name_line.dart';
import 'event_cover_placeholder.dart';

class PopularEventInfo {
  const PopularEventInfo._({
    required this.label,
    required this.value,
    required this.iconAsset,
    required this.iconSize,
    required this.iconColor,
  });

  const PopularEventInfo.upNext(String track)
    : this._(
        label: 'Up next: ',
        value: track,
        iconAsset: 'assets/icons/queue_13.svg',
        iconSize: const Size(12.6667, 9.3333),
        iconColor: AppColors.textMuted,
      );

  const PopularEventInfo.theme(String theme)
    : this._(
        label: 'Theme: ',
        value: theme,
        iconAsset: 'assets/icons/theme_13.svg',
        iconSize: const Size.square(13.3333),
        iconColor: AppColors.textWarning,
      );

  PopularEventInfo.queue(int tracks)
    : this._(
        label: 'Queue: ',
        value: tracks == 0
            ? 'empty'
            : tracks == 1
            ? '1 track'
            : '$tracks tracks',
        iconAsset: 'assets/icons/queue_13.svg',
        iconSize: const Size(12.6667, 9.3333),
        iconColor: AppColors.textMuted,
      );

  final String label;

  final String value;

  final String iconAsset;
  final Size iconSize;
  final Color iconColor;
}

class PopularEventCard extends StatelessWidget {
  const PopularEventCard({
    super.key,
    this.image,
    required this.isPublic,
    this.startsIn,
    required this.title,
    required this.hostName,
    this.hostId,
    required this.info,
    this.onTap,
  });

  final ImageProvider? image;

  final bool isPublic;

  final String? startsIn;

  final String title;

  final String hostName;

  final String? hostId;

  final PopularEventInfo info;

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: image == null
                    ? const SizedBox(
                        width: 64,
                        height: 64,
                        child: EventCoverPlaceholder(noteHeight: 21),
                      )
                    : AppImage(
                        image: image!,
                        width: 64,
                        height: 64,
                        fit: BoxFit.cover,
                      ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Texts(
                  isPublic: isPublic,
                  startsIn: startsIn,
                  title: title,
                  hostName: hostName,
                  hostId: hostId,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _InfoLine(info: info),
        ],
      ),
    );
    final tap = onTap;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceChip,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: AppShadows.subtle,
      ),
      child: tap == null
          ? content
          : Semantics(
              button: true,
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: tap,
                  borderRadius: BorderRadius.circular(16),
                  child: content,
                ),
              ),
            ),
    );
  }
}

class _Texts extends StatelessWidget {
  const _Texts({
    required this.isPublic,
    required this.startsIn,
    required this.title,
    required this.hostName,
    required this.hostId,
  });

  final bool isPublic;
  final String? startsIn;
  final String title;
  final String hostName;
  final String? hostId;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _AccessPill(isPublic: isPublic),
            if (startsIn != null) ...[
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  startsIn!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _soft12,
                ),
              ),
            ],
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.body14SemiBold.copyWith(
              height: 20 / 14,
              letterSpacing: 0.14,
            ),
          ),
        ),
        NameLine(name: hostName, userId: hostId, style: _soft12),
      ],
    );
  }

  static TextStyle get _soft12 =>
      AppText.body12.copyWith(color: AppColors.textSoft, letterSpacing: 0.12);
}

class _AccessPill extends StatelessWidget {
  const _AccessPill({required this.isPublic});

  final bool isPublic;

  @override
  Widget build(BuildContext context) {
    final color = isPublic ? AppColors.textSuccessSoft : AppColors.textWarning;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isPublic
            ? AppColors.surfaceSuccessDeep
            : AppColors.surfaceRaised,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isPublic) ...[
              SvgPicture.asset(
                'assets/icons/lock_small.svg',
                width: 8,
                height: 10.5,
                colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
              ),
              const SizedBox(width: 2),
            ],
            Text(
              isPublic ? 'Public' : 'Invite-only',
              style: AppText.body11Medium.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.info});

  final PopularEventInfo info;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Row(
          children: [
            SvgPicture.asset(
              info.iconAsset,
              width: info.iconSize.width,
              height: info.iconSize.height,
              colorFilter: ColorFilter.mode(info.iconColor, BlendMode.srcIn),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text.rich(
                TextSpan(
                  style: AppText.body12.copyWith(
                    color: AppColors.textSoft,
                    letterSpacing: 0.12,
                  ),
                  children: [
                    TextSpan(text: info.label),
                    TextSpan(
                      text: info.value,
                      style: AppText.body12Medium.copyWith(
                        height: 18 / 12,
                        letterSpacing: 0.12,
                      ),
                    ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
