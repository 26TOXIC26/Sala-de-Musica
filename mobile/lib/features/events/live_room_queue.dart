import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_image.dart';
import 'event_cover_placeholder.dart';
import 'live_room_data.dart';

/// The line above the queue: *Up Next*, a chip *Democratic Queue*, and *Top voted plays
/// next* on the right.
///
/// Figma: `1:1475`, 350 x 30: the title in Plus Jakarta Sans SemiBold 22 (a line of 30,
/// tracking -0.22), 8, the chip (the card color, 8 and 2 inside, Inter Regular 12 in the
/// soft color), and the sentence on the right (Inter Regular 12, a line of 18, tracking
/// 0.12, soft).
class LiveRoomQueueHeading extends StatelessWidget {
  const LiveRoomQueueHeading({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 30,
      child: Row(
        children: [
          Text(
            'Up Next',
            style: AppText.title22.copyWith(
              height: 30 / 22,
              letterSpacing: -0.22,
            ),
          ),
          const SizedBox(width: 8),
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surfaceCard,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              child: Text(
                'Democratic Queue',
                maxLines: 1,
                style: AppText.body12.copyWith(
                  color: AppColors.textSoft,
                  height: 16 / 12,
                ),
              ),
            ),
          ),
          // The sentence takes the room that the title and the chip leave, at the right
          // edge (a `Spacer` and a `Flexible` would share that room and cut it).
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: Text(
                'Top voted plays next',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body12.copyWith(
                  color: AppColors.textSoft,
                  letterSpacing: 0.12,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One song of the queue.
///
/// Figma: `1:1483` and `1:1510`, 350 wide, the chip color, corners of 12, 8 inside and 8
/// between the parts. From the left: the rank (24 wide: Plus Jakarta Sans 18, cyan and
/// Bold for the first, soft and SemiBold for the others; the first has a small cyan
/// triangle under it), the cover (48, corners of 8; the first has a cyan tint on it), the
/// name (Inter SemiBold 14, a line of 20) with the tag *NEXT* for the first, the artist
/// (Inter Regular 12, soft), and the vote button on the right: 40 high, corners of 12, a
/// thumb of 14 and the score (Inter SemiBold 14); it is cyan for the song that the user
/// voted for, and the card color for the others.
///
/// **Not drawn:** the line *+3 votes in last 2m*, and *Queued by Maya Lin* (the backend
/// gives no names and no times for the votes), so a row is 64 high, not 73.
class LiveRoomTrackRow extends StatelessWidget {
  const LiveRoomTrackRow({
    super.key,
    required this.rank,
    required this.track,
    this.onVote,
  });

  /// The place in the queue, from 1.
  final int rank;

  final LiveRoomTrack track;

  /// The vote button. `null` means that it does nothing yet (4.15).
  final VoidCallback? onVote;

  bool get _isFirst => rank == 1;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceChip,
        borderRadius: BorderRadius.circular(12),
        boxShadow: _isFirst ? AppShadows.subtle : null,
      ),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Row(
          children: [
            _Rank(rank: rank),
            const SizedBox(width: 8),
            _Thumbnail(cover: track.cover, tinted: _isFirst),
            const SizedBox(width: 8),
            Expanded(
              child: _Meta(track: track, isNext: _isFirst),
            ),
            const SizedBox(width: 8),
            _VoteButton(track: track, onPressed: onVote),
          ],
        ),
      ),
    );
  }
}

class _Rank extends StatelessWidget {
  const _Rank({required this.rank});

  final int rank;

  @override
  Widget build(BuildContext context) {
    final first = rank == 1;
    return SizedBox(
      width: 24,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$rank',
            maxLines: 1,
            // Plus Jakarta Sans 18, a line of 24, tracking -0.09: Bold and cyan for the
            // first, SemiBold and soft for the others.
            style: AppText.title18.copyWith(
              fontWeight: first ? FontWeight.w700 : FontWeight.w600,
              color: first ? AppColors.actionPrimary : AppColors.textSoft,
              height: 24 / 18,
              letterSpacing: -0.09,
            ),
          ),
          if (first)
            SvgPicture.asset(
              'assets/icons/caret_up_5.svg',
              width: 5,
              height: 2.5,
              colorFilter: const ColorFilter.mode(
                AppColors.actionPrimary,
                BlendMode.srcIn,
              ),
            ),
        ],
      ),
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.cover, required this.tinted});

  final ImageProvider? cover;
  final bool tinted;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 48,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (cover == null)
              const EventCoverPlaceholder(noteHeight: 18)
            else
              AppImage(
                image: cover!,
                fit: BoxFit.cover,
                // A cover that cannot be loaded is the same as no cover.
                errorBuilder: (context, error, stackTrace) =>
                    const EventCoverPlaceholder(noteHeight: 18),
              ),
            if (tinted) ColoredBox(color: AppColors.surfaceTealTint),
          ],
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.track, required this.isNext});

  final LiveRoomTrack track;
  final bool isNext;

  @override
  Widget build(BuildContext context) {
    final title = Text(
      track.title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      // Inter SemiBold 14, a line of 20, tracking 0.14.
      style: AppText.body14SemiBold.copyWith(
        height: 20 / 14,
        letterSpacing: 0.14,
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isNext)
          Row(
            children: [
              Flexible(child: title),
              const SizedBox(width: 6),
              const _NextTag(),
            ],
          )
        else
          title,
        Text(
          track.artist,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          // Inter Regular 12, a line of 18, tracking 0.12, soft.
          style: AppText.body12.copyWith(
            color: AppColors.textSoft,
            letterSpacing: 0.12,
          ),
        ),
      ],
    );
  }
}

/// The small tag *NEXT*: cyan words on a tint of cyan, corners of 4.
class _NextTag extends StatelessWidget {
  const _NextTag();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.effectTealGlow,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Text(
          'NEXT',
          maxLines: 1,
          // Inter SemiBold 10, a line of 15, tracking 0.5, cyan.
          style: AppText.body10.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.actionPrimary,
            height: 15 / 10,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }
}

class _VoteButton extends StatelessWidget {
  const _VoteButton({required this.track, required this.onPressed});

  final LiveRoomTrack track;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final mine = track.isMine;
    final borderRadius = BorderRadius.circular(12);
    final ink = mine ? AppColors.textOnPrimary : AppColors.textSoft;
    return Semantics(
      container: true,
      button: true,
      enabled: true,
      selected: mine,
      label: 'Vote for ${track.title}, currently ${track.votes} votes',
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            boxShadow: mine ? AppShadows.subtle : null,
          ),
          child: Material(
            color: mine ? AppColors.actionPrimary : AppColors.surfaceCard,
            borderRadius: borderRadius,
            child: InkWell(
              onTap: onPressed,
              borderRadius: borderRadius,
              child: SizedBox(
                height: 40,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SvgPicture.asset(
                        'assets/icons/thumb_up_12.svg',
                        width: 14,
                        height: 13.3333,
                        colorFilter: ColorFilter.mode(ink, BlendMode.srcIn),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${track.votes}',
                        maxLines: 1,
                        // Inter SemiBold 14, a line of 16, tracking 0.28.
                        style: AppText.body14SemiBold.copyWith(
                          color: ink,
                          height: 16 / 14,
                          letterSpacing: 0.28,
                        ),
                      ),
                    ],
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
