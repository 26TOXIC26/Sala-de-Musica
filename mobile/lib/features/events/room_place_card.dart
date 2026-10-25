import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

/// The place of the event, in a card: a small green tile with a pin, the name of the
/// place in strong letters, and a line under it.
///
/// Figma: `1:1211`, the chip color, corners of 12, 14 inside. The tile is 30.86 x 32
/// (corners of 8, the dark green at 60 percent, a pin of 12 x 15), then 10, then the
/// name (Inter SemiBold 14, a line of 20, tracking 0.14) and the line (Inter Regular
/// 12, a line of 18, tracking 0.12, soft).
///
/// **Not drawn:** the hardware (*Sonos Arc Proximity Anchor #4*) and the pill *Active
/// Radar*: the backend has neither. An event has only a point (latitude and
/// longitude) and a radius. A card with [hasPlace] `false` has the tile and the pin
/// in gray: no place yet.
class RoomPlaceCard extends StatelessWidget {
  const RoomPlaceCard({
    super.key,
    required this.title,
    required this.subtitle,
    this.hasPlace = true,
  });

  /// The name of the place (`My position`), or what is missing.
  final String title;

  /// The line under it (the numbers of the place, or what to do).
  final String subtitle;

  /// `false`: the tile and the pin are gray.
  final bool hasPlace;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceChip,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: hasPlace
                    ? AppColors.surfaceSuccessDeep.withValues(alpha: 0.6)
                    : AppColors.surfaceCard,
                borderRadius: BorderRadius.circular(8),
              ),
              child: SizedBox(
                width: 30.86,
                height: 32,
                child: Center(
                  child: SvgPicture.asset(
                    'assets/icons/map_pin_15.svg',
                    width: 12,
                    height: 15,
                    colorFilter: ColorFilter.mode(
                      hasPlace ? AppColors.statusSuccess : AppColors.textMuted,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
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
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body12.copyWith(
                      color: AppColors.textSoft,
                      letterSpacing: 0.12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
