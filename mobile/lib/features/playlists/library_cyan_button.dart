import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';

/// The cyan button of the Library: an icon and a word, 36 high, with the shadow of a
/// floating card. *New Playlist* (at the top) and *Create Playlist* (in the empty card) are
/// made with it.
///
/// Figma: `1:2103` and `1:2292`. The main cyan, corners of 12, 8 above and under, the icon
/// and the words 4 apart (Inter Semi Bold 14, a line of 20, tracking 0.14, in the page
/// color). [horizontalPadding] is 16 for *New Playlist* and 24 for *Create Playlist*;
/// [expanded] makes the button as wide as the space it has (the content stays in the
/// middle).
class LibraryCyanButton extends StatelessWidget {
  const LibraryCyanButton({
    super.key,
    required this.label,
    required this.iconAsset,
    required this.iconSize,
    this.horizontalPadding = 16,
    this.expanded = false,
    this.onPressed,
  });

  /// The words, also the name that a screen reader says.
  final String label;

  /// An SVG file of `assets/icons`, before the words.
  final String iconAsset;

  /// The size of the icon, as Figma draws it.
  final Size iconSize;

  final double horizontalPadding;

  final bool expanded;

  /// What a tap does. `null` means that it does nothing yet.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(12);
    return Semantics(
      container: true,
      button: true,
      enabled: true,
      label: label,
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
                padding: EdgeInsets.symmetric(
                  horizontal: horizontalPadding,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SvgPicture.asset(
                      iconAsset,
                      width: iconSize.width,
                      height: iconSize.height,
                      colorFilter: const ColorFilter.mode(
                        AppColors.textOnPrimary,
                        BlendMode.srcIn,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      label,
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
