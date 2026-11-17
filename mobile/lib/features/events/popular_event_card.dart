import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_image.dart';
import '../../shared/widgets/name_line.dart';
import 'event_cover_placeholder.dart';

/// The small line at the bottom of a *Popular Tonight* card: an icon, a gray word
/// and a white value (*Up next:* *Bicep — Glue*, *Theme:* *'70s Japanese City Pop*).
class PopularEventInfo {
  const PopularEventInfo._({
    required this.label,
    required this.value,
    required this.iconAsset,
    required this.iconSize,
    required this.iconColor,
  });

  /// The track that comes next in the queue. Figma: a list-music icon of 12.7 x 9.3
  /// in the muted color.
  const PopularEventInfo.upNext(String track)
    : this._(
        label: 'Up next: ',
        value: track,
        iconAsset: 'assets/icons/queue_13.svg',
        iconSize: const Size(12.6667, 9.3333),
        iconColor: AppColors.textMuted,
      );

  /// The theme of the evening. Figma: a ring icon of 13.3 in cyan.
  const PopularEventInfo.theme(String theme)
    : this._(
        label: 'Theme: ',
        value: theme,
        iconAsset: 'assets/icons/theme_13.svg',
        iconSize: const Size.square(13.3333),
        iconColor: AppColors.textWarning,
      );

  /// The length of the queue (`Queue: 3 tracks`). Figma has no such line; the API has
  /// no *next track* in the list of events, but it has the number of tracks, so the
  /// card says that.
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

  /// The gray word before the value, with its space.
  final String label;

  /// The white value.
  final String value;

  /// The icon and its size (the numbers of Figma) and color.
  final String iconAsset;
  final Size iconSize;
  final Color iconColor;
}

/// One card of *Popular Tonight*: a small photo, a pill (*Public* or *Invite-only*),
/// when it starts, the name, the host, and a line with the next track or the theme.
///
/// Figma: `1:647` and `1:684`, 350 wide, the chip color, corners of 16, a very light
/// shadow, 16 inside and 16 between the blocks. The photo is 64 with corners of 12,
/// 8 from the texts. The line at the bottom is the card color, corners of 12, 8 inside.
///
/// **Not drawn, because the API has nothing for them:** the number of people who
/// RSVP'd and their faces, the *RSVP* and *Request Invite* buttons, *Verified
/// Members*, *Curated queue*, the countdown (*04:29*) and the seal of the theme line.
/// Without them the bottom row of Figma is gone, so the card is shorter.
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

  /// The small photo. `null` draws a dark tile with a music note.
  final ImageProvider? image;

  /// `true`: the green pill *Public*. `false`: the gray pill *Invite-only*.
  final bool isPublic;

  /// When it starts, already written (`Starts in 40m`). `null` shows nothing.
  final String? startsIn;

  /// The name of the event.
  final String title;

  /// The name of the host.
  final String hostName;

  /// The id of the host. With it the name opens the profile of the host (mini phase 8.5).
  final String? hostId;

  /// The line at the bottom.
  final PopularEventInfo info;

  /// A tap on the card (it opens the room). `null` means that it does nothing.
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
          // A screen reader hears a button with the texts of the card.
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

/// The pill and the start time, then the name, then the host.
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
        // Figma: 4 above the name.
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            // Figma: Inter SemiBold 14, a line of 20, tracking 0.14.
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

  /// Inter Regular 12, a line of 18, tracking 0.12, in the soft color.
  static TextStyle get _soft12 =>
      AppText.body12.copyWith(color: AppColors.textSoft, letterSpacing: 0.12);
}

/// *Public* (dark green) or *Invite-only* (gray with a small lock).
///
/// Figma: Inter Medium 11, 8 on the sides, 2 above and below, fully round. The lock
/// is 8 x 10.5 and 2 before the word.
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

/// The line at the bottom: the card color, corners of 12, 8 inside, an icon, 8, then
/// the gray word and the white value (Inter 12, a line of 18, tracking 0.12).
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
