import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_tappable.dart';

/// The line above a section of the Events tab: the name of the section on the left
/// (*Live Near You*, *Your Invitations*, *Popular Tonight*) and a small word on the
/// right (*Radar active*, *1 pending*, *See all*). It is 24 high.
///
/// Figma: the first `Container` of each `Section` of `1:502`. The title is Plus
/// Jakarta Sans SemiBold 18 (a line of 24, tracking -0.09). The word on the right is
/// Inter Medium 12 (a line of 16, tracking 0.24). *Live Near You* has a green arrow
/// of 13.5 before the title, 6 away; *See all* has a small cyan arrow after it, 2
/// away.
class EventsSectionHeader extends StatelessWidget {
  const EventsSectionHeader({
    super.key,
    required this.title,
    this.label,
    this.labelColor = AppColors.textSoft,
    this.leadingIconAsset,
    this.showChevron = false,
    this.onLabelTap,
  });

  /// The name of the section.
  final String title;

  /// The word on the right. `null` shows nothing there.
  final String? label;

  /// Its color: cyan for *Radar active* and *See all*, soft for *1 pending*.
  final Color labelColor;

  /// A green icon of 13.5 before the title (*Live Near You*).
  final String? leadingIconAsset;

  /// A small arrow after the word (*See all*).
  final bool showChevron;

  /// A tap on the word. `null` means: it is only a text.
  final VoidCallback? onLabelTap;

  @override
  Widget build(BuildContext context) {
    final text = label;
    Widget? right;
    if (text != null) {
      final word = Text(
        text,
        style: AppText.body12Medium.copyWith(
          color: labelColor,
          height: 16 / 12,
          letterSpacing: 0.24,
        ),
      );
      right = showChevron
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                word,
                const SizedBox(width: 2),
                SvgPicture.asset(
                  'assets/icons/chevron_right_7.svg',
                  width: 4.3167,
                  height: 7,
                  colorFilter: ColorFilter.mode(labelColor, BlendMode.srcIn),
                ),
              ],
            )
          : word;
      if (onLabelTap != null) {
        right = Semantics(
          container: true,
          button: true,
          label: text,
          child: ExcludeSemantics(
            // The hand of the mouse, the Tab key and Enter work too.
            child: AppTappable(
              onTap: onLabelTap,
              borderRadius: BorderRadius.circular(4),
              child: right,
            ),
          ),
        );
      }
    }

    return SizedBox(
      height: 24,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (leadingIconAsset != null) ...[
                  SvgPicture.asset(
                    leadingIconAsset!,
                    width: 13.5,
                    height: 13.5,
                    colorFilter: const ColorFilter.mode(
                      AppColors.statusSuccess,
                      BlendMode.srcIn,
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Flexible(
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
              ],
            ),
          ),
          ?right,
        ],
      ),
    );
  }
}
