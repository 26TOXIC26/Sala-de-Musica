import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';

/// The cyan button *New Playlist* at the top of the Library.
///
/// Figma: the Button of `1:2103`, 36 high and 131.5 wide: the main cyan, corners of 12,
/// 16 at the sides and 8 above and under, a plus of 10.5 and the words (Inter Semi Bold
/// 14, a line of 20, tracking 0.14, in the page color) 4 apart. Its shadow is the one of a
/// floating card.
class NewPlaylistButton extends StatelessWidget {
  const NewPlaylistButton({super.key, this.onPressed});

  /// What a tap does. `null` means that it does nothing yet (5.7 opens the sheet).
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(12);
    return Semantics(
      container: true,
      button: true,
      enabled: true,
      label: 'New Playlist',
      // The button inside is hidden from the screen reader (one node, one name), so the
      // tap goes on this node.
      onTap: onPressed,
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            boxShadow: AppShadows.floating,
          ),
          child: Material(
            color: AppColors.actionPrimary,
            borderRadius: borderRadius,
            child: InkWell(
              onTap: onPressed,
              borderRadius: borderRadius,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SvgPicture.asset(
                      'assets/icons/plus_11.svg',
                      width: 10.5,
                      height: 10.5,
                      colorFilter: const ColorFilter.mode(
                        AppColors.textOnPrimary,
                        BlendMode.srcIn,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'New Playlist',
                      maxLines: 1,
                      // Inter Semi Bold 14, a line of 20, tracking 0.14.
                      style: AppText.body14SemiBold.copyWith(
                        color: AppColors.textOnPrimary,
                        height: 20 / 14,
                        letterSpacing: 0.14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
