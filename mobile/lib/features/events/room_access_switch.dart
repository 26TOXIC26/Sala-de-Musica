import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';

/// The two-part switch *Public (Nearby)* and *Private (Invite)* of the Create Room form
/// (`is_public` of `POST events/`): a dark box with two buttons, the one that is on is
/// raised.
///
/// Figma: `1:1238`. The box is the page color, corners of 12, 4 inside and 4 between the
/// buttons; a button is 40 high (10 above and under a line of 20), corners of 8, an icon
/// (6 before the text) and the text in Inter SemiBold 14 (a line of 20, tracking 0.14). The
/// button that is on has the chip color, a very light shadow, a cyan icon and white text;
/// the other one has a soft icon and soft text. Figma gives each button the width of its
/// content, which leaves a gap on the right; here both are half of the box.
class RoomAccessSwitch extends StatelessWidget {
  const RoomAccessSwitch({
    super.key,
    required this.isPublic,
    required this.onChanged,
  });

  /// `true`: *Public (Nearby)* is on. `false`: *Private (Invite)*.
  final bool isPublic;

  /// Called with the new value when the user taps the button that is off.
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.backgroundPage,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          children: [
            Expanded(
              child: _Option(
                label: 'Public (Nearby)',
                iconAsset: 'assets/icons/globe_13.svg',
                iconSize: const Size.square(13.3333),
                isOn: isPublic,
                onTap: () => onChanged(true),
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: _Option(
                label: 'Private (Invite)',
                iconAsset: 'assets/icons/lock_14.svg',
                iconSize: const Size(10.6667, 14),
                isOn: !isPublic,
                onTap: () => onChanged(false),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.label,
    required this.iconAsset,
    required this.iconSize,
    required this.isOn,
    required this.onTap,
  });

  final String label;
  final String iconAsset;
  final Size iconSize;
  final bool isOn;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(8);
    return Semantics(
      container: true,
      button: true,
      selected: isOn,
      inMutuallyExclusiveGroup: true,
      label: label,
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            boxShadow: isOn ? AppShadows.subtle : null,
          ),
          child: Material(
            color: isOn ? AppColors.surfaceChip : AppColors.surfaceTransparent,
            borderRadius: borderRadius,
            child: InkWell(
              onTap: onTap,
              borderRadius: borderRadius,
              child: SizedBox(
                height: 40,
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SvgPicture.asset(
                        iconAsset,
                        width: iconSize.width,
                        height: iconSize.height,
                        colorFilter: ColorFilter.mode(
                          isOn ? AppColors.actionPrimary : AppColors.textSoft,
                          BlendMode.srcIn,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body14SemiBold.copyWith(
                            height: 20 / 14,
                            letterSpacing: 0.14,
                            color: isOn
                                ? AppColors.textPrimary
                                : AppColors.textSoft,
                          ),
                        ),
                      ),
                    ],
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
