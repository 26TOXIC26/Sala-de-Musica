import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';

/// The title block of the Events tab: *Discover Events*, a short sentence under it,
/// and the round button of the radar on the right.
///
/// Figma: `1:506`, 350 x 66. The title is Plus Jakarta Sans SemiBold 22 (a line of 30,
/// tracking -0.22), the sentence Inter Regular 12 (a line of 18) in the soft color, at
/// most 268 wide (ours 280), so it goes on 2 lines. The button is 40 high, the chip color, corners
/// of 12, with a cyan radar of 17.
///
/// A wide window puts the search box of the page in this line too ([search]), between
/// the texts and the button, so the list starts higher.
class EventsIntro extends StatelessWidget {
  const EventsIntro({super.key, this.onRadar, this.search});

  /// What the radar button does. It does nothing yet (the filter *Nearby* uses it in
  /// mini phase 4.6).
  final VoidCallback? onRadar;

  /// A widget between the texts and the radar button (the search box of a wide
  /// window), or `null`: nothing there, like Figma. It must have its own width.
  final Widget? search;

  /// The widest that the two texts get.
  static const double textsMaxWidth = 280;

  /// The space between the texts and the [search], and between the [search] and the
  /// radar button.
  static const double searchGapBefore = 24;
  static const double searchGapAfter = 12;

  /// The width of the radar button.
  static const double radarSize = 40;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          // The texts take the room that the button leaves, up to 280 (Figma: 268; the
          // letters of a phone are a little wider, and the sentence must still break
          // after "shared" like Figma).
          child: Align(
            alignment: Alignment.centerLeft,
            // As high as the texts, also in a place with a fixed height.
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: textsMaxWidth),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Discover Events',
                    style: AppText.title22.copyWith(
                      height: 30 / 22,
                      letterSpacing: -0.22,
                    ),
                  ),
                  Text(
                    'Live social rooms, proximity beats, and shared queues',
                    style: AppText.body12.copyWith(
                      color: AppColors.textSoft,
                      letterSpacing: 0.12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (search != null) ...[
          const SizedBox(width: searchGapBefore),
          search!,
          const SizedBox(width: searchGapAfter),
        ],
        _RadarButton(onPressed: onRadar ?? () {}),
      ],
    );
  }
}

class _RadarButton extends StatelessWidget {
  const _RadarButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      enabled: true,
      label: 'Nearby radar',
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          boxShadow: AppShadows.subtle,
        ),
        child: Material(
          color: AppColors.surfaceChip,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: EventsIntro.radarSize,
              height: EventsIntro.radarSize,
              child: Center(
                child: SvgPicture.asset(
                  'assets/icons/radar_17.svg',
                  width: 16.6667,
                  height: 11.7917,
                  colorFilter: const ColorFilter.mode(
                    AppColors.actionPrimary,
                    BlendMode.srcIn,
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
