import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../events/event_cover_placeholder.dart';

/// *View all (12)* at the right of the title *Curated Vinyl Crates*: it opens the Library.
///
/// Figma: `1:1799`: the words (Inter Medium 12, a line of 16, tracking 0.24, soft) and 2
/// after them a soft chevron of 4.32 x 7.
class ViewAllLink extends StatelessWidget {
  const ViewAllLink({super.key, required this.count, required this.onTap});

  /// How many crates the user has.
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = 'View all ($count)';
    return Semantics(
      // A node of its own, also under a parent with words.
      container: true,
      button: true,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: AppText.body12Medium.copyWith(
                height: 16 / 12,
                letterSpacing: 0.24,
                color: AppColors.textSoft,
              ),
            ),
            const SizedBox(width: 2),
            SvgPicture.asset(
              'assets/icons/chevron_right_7.svg',
              height: 7,
              colorFilter: const ColorFilter.mode(
                AppColors.textSoft,
                BlendMode.srcIn,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The crates of the user, 2 side by side, 8 apart (Figma `1:1804`). One crate keeps the
/// width of one column.
class CrateRow extends StatelessWidget {
  const CrateRow({super.key, required this.cards});

  /// One or two [CrateCard]s.
  final List<Widget> cards;

  @override
  Widget build(BuildContext context) {
    assert(cards.isNotEmpty && cards.length <= 2, 'One or two crates.');
    return Row(
      children: [
        Expanded(child: cards.first),
        const SizedBox(width: 8),
        Expanded(child: cards.length > 1 ? cards[1] : const SizedBox()),
      ],
    );
  }
}

/// One crate (a playlist the user made) of *Curated Vinyl Crates* on the Profile page.
///
/// Figma: *Late Night Synthesis* (`1:1805`), 171 x 219: the chip color, corners of 12,
/// the shadow of a floating thing, 8 inside; the picture is square (155: the raised color,
/// corners of 8) with the pill *24 Tracks* 8 from its bottom left (the page color, round,
/// 8 and 2 inside: cyan bars of 8 and 4 after them the words in Inter Medium 12, a line
/// of 16, tracking 0.24); 10 under the picture the name (Inter Semi Bold 14, a line of
/// 20, tracking 0.14) and the line under it (Inter Regular 12, a line of 18, tracking
/// 0.12, soft). The whole card is one button: it opens the editor.
class CrateCard extends StatelessWidget {
  const CrateCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.tracksCount,
    this.cover,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final int tracksCount;

  /// The picture. `null`: the music note.
  final ImageProvider? cover;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final picture = cover;
    return Semantics(
      // A node of its own, also under a parent with words (a button alone would take
      // the words of the parent in its label).
      container: true,
      button: true,
      label: '$title, $subtitle, ${_tracks(tracksCount)}',
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfaceChip,
            borderRadius: BorderRadius.circular(12),
            boxShadow: AppShadows.floating,
          ),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AspectRatio(
                  aspectRatio: 1,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: ColoredBox(
                      color: AppColors.surfaceRaised,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (picture == null)
                            const EventCoverPlaceholder(noteHeight: 32)
                          else
                            Image(
                              image: picture,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  const EventCoverPlaceholder(noteHeight: 32),
                            ),
                          Positioned(
                            left: 8,
                            bottom: 8,
                            child: _TracksPill(count: tracksCount),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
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
                  subtitle,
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
        ),
      ),
    );
  }
}

String _tracks(int count) => count == 1 ? '1 Track' : '$count Tracks';

class _TracksPill extends StatelessWidget {
  const _TracksPill({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.backgroundPage,
        borderRadius: BorderRadius.circular(9999),
        boxShadow: AppShadows.subtle,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Row(
          children: [
            SvgPicture.asset(
              'assets/icons/bars_8.svg',
              height: 8,
              colorFilter: const ColorFilter.mode(
                AppColors.actionPrimary,
                BlendMode.srcIn,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              _tracks(count),
              style: AppText.body12Medium.copyWith(
                height: 16 / 12,
                letterSpacing: 0.24,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
