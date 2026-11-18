import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/track_artwork.dart';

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

  final String? artworkUrl;

  final int votes;

  final int queueSize;
}

class UpNextCard extends StatelessWidget {
  const UpNextCard({super.key, required this.next, this.onViewQueue});

  final NowPlayingNext next;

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
