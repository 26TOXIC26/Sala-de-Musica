import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/track_artwork.dart';

/// The next song of the queue, as the Now Playing page shows it.
class NowPlayingNext {
  const NowPlayingNext({
    required this.title,
    required this.artist,
    this.artworkUrl,
    required this.votes,
    required this.queueSize,
  });

  final String title;
  final String artist;

  /// The address of the cover, or `null` for the music note.
  final String? artworkUrl;

  /// The votes of the song.
  final int votes;

  /// How many songs wait in the queue (the link says *View Queue (14)*).
  final int queueSize;
}

/// The card *Up next in queue*: the small title with the link *View Queue (14)*, and
/// under it the next song with its votes.
///
/// Figma: `1:2031`, 350 x 88, the chip color, corners of 12, 8 inside, the same two
/// shadows as a floating card. The song is a row of 334 x 52 in the text field color
/// (corners of 8): the cover of 40, the title (Inter Semi Bold 14, a line of 20,
/// spacing 0.14), the artist (Inter Regular 12 in soft), and on the right a pill with a
/// thumb and the number of votes.
class UpNextCard extends StatelessWidget {
  const UpNextCard({super.key, required this.next, this.onViewQueue});

  final NowPlayingNext next;

  /// What the link *View Queue* does. `null` hides the link.
  final VoidCallback? onViewQueue;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceChip,
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppShadows.floating,
      ),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 20,
              child: Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'UP NEXT IN QUEUE',
                      style: AppText.label.copyWith(color: AppColors.textSoft),
                    ),
                    if (onViewQueue != null)
                      _ViewQueueLink(
                        label: 'View Queue (${next.queueSize})',
                        onPressed: onViewQueue!,
                      ),
                  ],
                ),
              ),
            ),
            _NextSong(next: next),
          ],
        ),
      ),
    );
  }
}

/// *View Queue (14)* in cyan, with an arrow.
class _ViewQueueLink extends StatelessWidget {
  const _ViewQueueLink({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: true,
      label: label,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(4),
        child: ExcludeSemantics(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: AppText.body12Medium.copyWith(
                  color: AppColors.actionPrimary,
                  height: 16 / 12,
                  letterSpacing: 0.24,
                ),
              ),
              const SizedBox(width: 2),
              SvgPicture.asset(
                'assets/icons/arrow_right_9.svg',
                width: 9.3333,
                height: 9.3333,
                colorFilter: const ColorFilter.mode(
                  AppColors.actionPrimary,
                  BlendMode.srcIn,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The row of the next song: cover, texts, votes.
class _NextSong extends StatelessWidget {
  const _NextSong({required this.next});

  final NowPlayingNext next;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${next.title}, ${next.artist}, ${next.votes} votes',
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfaceTextField,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
            child: Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: AppShadows.subtle,
                  ),
                  child: TrackArtwork(url: next.artworkUrl, size: 40),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        next.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body14SemiBold.copyWith(
                          height: 20 / 14,
                          letterSpacing: 0.14,
                        ),
                      ),
                      Text(
                        next.artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body12.copyWith(
                          color: AppColors.textSoft,
                          letterSpacing: 0.12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                _VotesPill(votes: next.votes),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A pill of 24 with a thumb and the number of votes, cyan on cyan at 20%.
class _VotesPill extends StatelessWidget {
  const _VotesPill({required this.votes});

  final int votes;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.actionPrimary.withValues(alpha: 0.20),
        borderRadius: BorderRadius.circular(12),
      ),
      child: SizedBox(
        height: 24,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SvgPicture.asset(
                'assets/icons/thumb_up_12.svg',
                width: 12.25,
                height: 11.6667,
                colorFilter: const ColorFilter.mode(
                  AppColors.actionPrimary,
                  BlendMode.srcIn,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                '$votes',
                style: AppText.body12Medium.copyWith(
                  color: AppColors.actionPrimary,
                  height: 16 / 12,
                  letterSpacing: 0.24,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
