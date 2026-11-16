import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';

/// The cyan button *Suggest a track* of the live room.
///
/// Figma: `1:1456`, 48 high, corners of 12, a light shadow, a plus of 11.7 and the words
/// (Inter SemiBold 14, a line of 20, tracking 0.14, in the page color) in the middle, 8
/// apart. Figma puts the button next to a button with the faces of the listeners and
/// their number; the backend has no list of listeners, so the button takes the whole
/// width.
class LiveRoomSuggestButton extends StatelessWidget {
  const LiveRoomSuggestButton({super.key, this.onPressed});

  /// What a tap does. `null` means that it does nothing yet (4.17 opens the search).
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(12);
    return Semantics(
      container: true,
      button: true,
      enabled: true,
      label: 'Suggest a track',
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            boxShadow: AppShadows.subtle,
          ),
          child: Material(
            color: AppColors.actionPrimary,
            borderRadius: borderRadius,
            child: InkWell(
              onTap: onPressed,
              borderRadius: borderRadius,
              child: SizedBox(
                height: 48,
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SvgPicture.asset(
                        'assets/icons/plus_12.svg',
                        width: 11.6667,
                        height: 11.6667,
                        colorFilter: const ColorFilter.mode(
                          AppColors.textOnPrimary,
                          BlendMode.srcIn,
                        ),
                      ),
                      const SizedBox(width: 8),
                      // A narrow button (a small phone with *Invite* beside it, or
                      // big letters) ends the words with "…" instead of overflowing.
                      Flexible(
                        child: Text(
                          'Suggest a track',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          // Inter SemiBold 14, a line of 20, tracking 0.14.
                          style: AppText.body14SemiBold.copyWith(
                            color: AppColors.textOnPrimary,
                            height: 20 / 14,
                            letterSpacing: 0.14,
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
