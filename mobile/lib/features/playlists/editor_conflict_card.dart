import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';

/// The card that tells the user that somebody else moved a song at the same moment, and that
/// the list was loaded again with the order of the other person (*Order Conflict Resolved*).
///
/// Figma: *Collaborative Conflict Resolution Card* (`1:188`), 350 wide: the card color,
/// corners of 12, 16 inside and 8 between the parts, the shadow of the floating buttons. On the
/// left a round icon of 32 (the error color of the surface, with two arrows that meet in cyan);
/// next to it the title (Plus Jakarta Sans SemiBold 18, a line of 24, tracking -0.09) with the
/// time at the right end (Inter Medium 12, a line of 16, tracking 0.24, soft), and under them
/// 2 lower the text (Inter 12, a line of 18, tracking 0.12, soft). Under that the buttons, at
/// the right, 4 lower: 28 high, corners of 8, 8 at the sides (Inter Medium 12, a line of 16).
///
/// **Figma has the words** *Devon and Julian rearranged tracks simultaneously. Auto-merged by
/// timestamp hierarchy.* and a second button *View History*. The backend knows neither who
/// moved nor a history, so the app says what it knows (see the plan, 5.9) and draws only
/// *Acknowledge*.
class EditorConflictCard extends StatelessWidget {
  const EditorConflictCard({
    super.key,
    required this.timeText,
    required this.onAcknowledge,
  });

  /// When it happened, for example *Just now* or *2m ago*.
  final String timeText;

  /// What *Acknowledge* does. `null` means that it does nothing.
  final VoidCallback? onAcknowledge;

  /// The words of the card.
  static const String title = 'Order Conflict Resolved';
  static const String message =
      'Someone changed the order at the same time. We loaded the latest order.';

  @override
  Widget build(BuildContext context) {
    final soft = AppText.body12.copyWith(
      color: AppColors.textSoft,
      height: 18 / 12,
      letterSpacing: 0.12,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppShadows.floating,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          // As high as its parts, also in a parent that has a fixed height.
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Figma: the circle is 32, 2 below the top of its box of 34.
                const Padding(padding: EdgeInsets.only(top: 2), child: _Icon()),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.title18.copyWith(
                                height: 24 / 18,
                                letterSpacing: -0.09,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            timeText,
                            style: AppText.body12Medium.copyWith(
                              color: AppColors.textSoft,
                              height: 16 / 12,
                              letterSpacing: 0.24,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(message, style: soft),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Align(
                alignment: Alignment.centerRight,
                child: _AcknowledgeButton(onPressed: onAcknowledge),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The round icon: 32, the error color of the surface, the two arrows (9 x 12.75) in the middle.
class _Icon extends StatelessWidget {
  const _Icon();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: AppColors.surfaceError,
          shape: BoxShape.circle,
        ),
        child: SvgPicture.asset(
          'assets/icons/merge_arrows_13.svg',
          width: 9,
          height: 12.75,
          colorFilter: const ColorFilter.mode(
            AppColors.textError,
            BlendMode.srcIn,
          ),
        ),
      ),
    );
  }
}

/// *Acknowledge*: cyan, 28 high, corners of 8, 8 at the sides.
class _AcknowledgeButton extends StatelessWidget {
  const _AcknowledgeButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(8);
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: 'Acknowledge',
      onTap: onPressed,
      child: Material(
        color: AppColors.actionPrimary,
        borderRadius: radius,
        child: InkWell(
          onTap: onPressed ?? () {},
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Text(
              'Acknowledge',
              style: AppText.body12Medium.copyWith(
                color: AppColors.textOnPrimary,
                height: 16 / 12,
                letterSpacing: 0.24,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
