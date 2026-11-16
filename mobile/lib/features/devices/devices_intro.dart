import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import 'devices_buttons.dart';

/// The top of the devices page: a small green label, the title and one sentence.
///
/// Figma: *Section - Warm Introduction Banner* (`1:2363`): 16 above, 8 under, 20 at the
/// sides, 4 between the three. The label is a green round of 20 with a small screen that
/// sends sound (11.7 x 9.3) and *SPATIAL AUDIO MESH* (Inter Medium 12, a line of 16,
/// tracking 0.6, green), 4 apart; the title is Plus Jakarta Sans **Bold** 28 (a line of
/// 36, tracking -0.42); the sentence is Inter Regular 14 (a line of 22, soft).
class DevicesIntro extends StatelessWidget {
  const DevicesIntro({super.key, this.padding = phonePadding});

  /// The space around it. A wide page gives none at the sides: its content column
  /// has its own (bonus VI.1).
  final EdgeInsets padding;

  /// Figma: 16 above, 8 under, 20 at the sides.
  static const EdgeInsets phonePadding = EdgeInsets.fromLTRB(20, 16, 20, 8);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 20,
                  height: 20,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.surfaceSuccessDeep,
                    shape: BoxShape.circle,
                  ),
                  child: SvgPicture.asset(
                    'assets/icons/cast_12.svg',
                    height: 9.3333,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Text(
                'SPATIAL AUDIO MESH',
                style: AppText.label.copyWith(color: AppColors.statusSuccess),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Semantics(
            header: true,
            child: Text(
              'Delegated Music Control',
              style: AppText.title28.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: -0.42,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Share playback authority with friends without handing over your '
            'phone.',
            style: AppText.body14.copyWith(color: AppColors.textSoft),
          ),
        ],
      ),
    );
  }
}

/// The line above the devices: *Active Sound Systems* with how many there are, and
/// *Rescan* on the right.
///
/// Figma: `1:2375`, 20 high. The title is Inter Semi Bold 14 (a line of 20, tracking
/// 0.14); the number is in a round pill of the card color (8 at the sides, 2 above and
/// under, Inter Medium 12, soft), 4 after it.
class DevicesHeading extends StatelessWidget {
  const DevicesHeading({
    super.key,
    this.title = 'Active Sound Systems',
    required this.count,
    required this.onRescan,
    this.rescan = true,
  });

  /// The words of the heading (*Shared with me* for the devices of the friends).
  final String title;

  /// `false`: no *Rescan* (the heading of the devices of the friends: the one above
  /// loads both lists).
  final bool rescan;

  /// How many devices there are. `null` means: not known yet (no pill).
  final int? count;

  /// What *Rescan* does.
  final VoidCallback? onRescan;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 20,
      child: Row(
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: AppText.body14SemiBold.copyWith(
                height: 20 / 14,
                letterSpacing: 0.14,
              ),
            ),
          ),
          if (count case final count?) ...[
            const SizedBox(width: 4),
            Semantics(
              label: count == 1 ? '1 device' : '$count devices',
              child: ExcludeSemantics(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceCard,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    child: Text(
                      '$count',
                      style: RescanButton.smallMedium.copyWith(
                        color: AppColors.textSoft,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
          const Spacer(),
          if (rescan) RescanButton(onPressed: onRescan),
        ],
      ),
    );
  }
}

/// The note at the end of the page: a shield in a round of 36, a title and three lines.
///
/// Figma: *Section - Reassuring Security Footer Note* (`1:2468`): 24 above, centered, 4
/// between the parts (and 4 more under the round). The round is the card color with a
/// light lift and a shield with a heart (13.3 x 16.7, light cyan); the title is Inter
/// Semi Bold 14 (a line of 20, tracking 0.14); the lines are Inter Regular 12 (a line of
/// 18, tracking 0.12, soft), cut where Figma cuts them (all shorter than its 320). Figma
/// says *queue authority*: the app has no queue on a device, so it says *playback
/// control*.
class DevicesSafetyNote extends StatelessWidget {
  const DevicesSafetyNote({super.key, this.padding = phonePadding});

  /// The space around it. A wide page gives none at the sides: its content column
  /// has its own (bonus VI.1).
  final EdgeInsets padding;

  /// Figma: 24 above, 20 at the sides.
  static const EdgeInsets phonePadding = EdgeInsets.fromLTRB(20, 24, 20, 0);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.surfaceCard,
                shape: BoxShape.circle,
                boxShadow: AppShadows.buttonLift,
              ),
              child: SvgPicture.asset(
                'assets/icons/shield_heart_17.svg',
                height: 16.6667,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Protected Session Delegation',
            style: AppText.body14SemiBold.copyWith(
              height: 20 / 14,
              letterSpacing: 0.14,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'You can revoke access instantly at any moment.\n'
            'Handing over playback control never exposes\n'
            'passwords, private libraries, or linked credentials.',
            textAlign: TextAlign.center,
            style: AppText.body12.copyWith(
              letterSpacing: 0.12,
              color: AppColors.textSoft,
            ),
          ),
        ],
      ),
    );
  }
}
