import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/track_artwork.dart';

class CommunityQueueCard extends StatelessWidget {
  const CommunityQueueCard({
    super.key,
    required this.roomName,
    required this.title,
    required this.artist,
    this.coverUrl,
    required this.score,
  });

  final String roomName;

  final String title;
  final String artist;

  final String? coverUrl;

  final int score;

  @override
  Widget build(BuildContext context) {
    final soft = AppText.body12Medium.copyWith(
      height: 16 / 12,
      letterSpacing: 0.24,
      color: AppColors.textSoft,
    );
    return Semantics(
      container: true,
      label: 'Top contender in $roomName: $title, $artist, $score votes',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const SizedBox(
                    width: 8,
                    height: 8,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.accentCyan,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Room: $roomName',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: soft,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('Top contender', style: soft),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _Cover(url: coverUrl),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body14SemiBold.copyWith(
                            height: 20 / 14,
                            letterSpacing: 0.14,
                          ),
                        ),
                        Text(
                          artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body12.copyWith(
                            letterSpacing: 0.12,
                            color: AppColors.textSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  _VoteCapsule(score: score),
                ],
              ),
              const SizedBox(height: 8 + 4),
              const _LevelBars(),
            ],
          ),
        ),
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        boxShadow: AppShadows.subtle,
      ),
      child: Stack(
        children: [
          TrackArtwork(url: url, size: 56),
          Positioned(
            left: 4,
            top: 4,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.backgroundPage,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  '#1',
                  style: AppText.body10.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 15 / 10,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VoteCapsule extends StatelessWidget {
  const _VoteCapsule({required this.score});

  final int score;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceChip,
        borderRadius: BorderRadius.circular(8),
        boxShadow: AppShadows.subtle,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          children: [
            SvgPicture.asset(
              'assets/icons/thumb_up_12.svg',
              height: 16.6667,
              colorFilter: const ColorFilter.mode(
                AppColors.accentCyan,
                BlendMode.srcIn,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '$score',
              style: AppText.body14SemiBold.copyWith(
                height: 16 / 14,
                letterSpacing: 0.28,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LevelBars extends StatelessWidget {
  const _LevelBars();

  static const _bars = [(10.0, 0.7), (12.0, 0.9), (6.0, 1.0), (8.0, 0.8)];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < _bars.length; i++) ...[
          if (i > 0) const SizedBox(width: 4),
          SizedBox(
            width: 4,
            height: _bars[i].$1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.accentCyan.withValues(alpha: _bars[i].$2),
                borderRadius: BorderRadius.circular(9999),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
