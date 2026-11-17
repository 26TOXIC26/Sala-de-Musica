import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/track_artwork.dart';

/// The card *Community Queue In Play* of the Home page: the song that leads the queue of a
/// live room, with its votes.
///
/// Figma: `1:849`, 350 wide: the card color, corners of 12, 16 inside, the shadow of a
/// floating thing, 8 between its rows. **The first row:** a cyan dot of 8 and 8 after it
/// *Room: Midnight Grooves*, and *Top contender* on the right (both Inter Medium 12, a line
/// of 16, tracking 0.24, soft). **The second row** (16 between its parts, in the middle of
/// the height): the cover of 56 (corners of 8, the small shadow) with the badge *#1* at
/// (4, 4) (the page color, corners of 4, 4 at the sides, Inter Bold 10, a line of 15), the
/// title (Inter Semi Bold 14, a line of 20, tracking 0.14) and the artist (Inter Regular 12,
/// a line of 18, tracking 0.12, soft), and on the right the vote capsule (the chip color,
/// corners of 8, 12 and 8 inside: a cyan thumb of 17.5 x 16.67 and 2 under it the score in
/// Inter Semi Bold 14, a line of 16, tracking 0.28). **The last row** (4 above): four cyan
/// bars of 4 wide, 4 apart (10, 12, 6 and 8 high, at 70, 90, 100 and 80%).
///
/// **Not drawn, because the backend has nothing for them:** the faces of the voters and
/// *+25 voting*, and *Up next in 1:42*.
class CommunityQueueCard extends StatelessWidget {
  const CommunityQueueCard({
    super.key,
    required this.roomName,
    required this.title,
    required this.artist,
    this.coverUrl,
    required this.score,
  });

  /// The name of the room (*Midnight Grooves*: the card writes *Room: ...*).
  final String roomName;

  /// The song that leads.
  final String title;
  final String artist;

  /// Its cover. `null`: the music note.
  final String? coverUrl;

  /// Its votes.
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
            // A wide Home page may make the card higher than its rows (beside the card of the
            // live room and the three buttons): the free room goes between the rows, so the
            // bars stay at the bottom. On a phone there is no free room, so no change.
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

/// The four small bars at the bottom of the card (a picture of sound, not a meter).
class _LevelBars extends StatelessWidget {
  const _LevelBars();

  static const _bars = [(10.0, 0.7), (12.0, 0.9), (6.0, 1.0), (8.0, 0.8)];

  @override
  Widget build(BuildContext context) {
    // The row is as high as its highest bar (12), and the bars are in its middle.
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
