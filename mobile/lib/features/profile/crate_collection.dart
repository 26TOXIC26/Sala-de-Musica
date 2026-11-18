import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_image.dart';
import '../../shared/widgets/app_tappable.dart';
import '../../shared/widgets/responsive_layout.dart';
import '../events/event_cover_placeholder.dart';

class ViewAllLink extends StatelessWidget {
  const ViewAllLink({super.key, required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = 'View all ($count)';
    return Semantics(
      container: true,
      button: true,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: AppTappable(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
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

class CrateGrid extends StatelessWidget {
  const CrateGrid({super.key, required this.cards});

  final List<Widget> cards;

  static const double minCrateWidth = 171;

  static const int maxCrates = 4;

  static const double gap = 8;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = ResponsiveGrid.columnsFor(
          constraints.maxWidth,
          minItemWidth: minCrateWidth,
          maxColumns: maxCrates,
          spacing: gap,
        );
        return ResponsiveGrid(
          minItemWidth: minCrateWidth,
          maxColumns: count,
          spacing: gap,
          runSpacing: gap,
          children: cards.take(count).toList(),
        );
      },
    );
  }
}

class CrateRow extends StatelessWidget {
  const CrateRow({super.key, required this.cards});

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

  final ImageProvider? cover;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final picture = cover;
    return Semantics(
      container: true,
      button: true,
      label: '$title, $subtitle, ${_tracks(tracksCount)}',
      onTap: onTap,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfaceChip,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borderSubtle),
          boxShadow: AppShadows.floating,
        ),
        child: AppTappable(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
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
                            AppImage(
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
