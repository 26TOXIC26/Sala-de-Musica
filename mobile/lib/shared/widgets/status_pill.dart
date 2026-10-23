import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

/// A small round label with an icon: the Pill of the design.
///
/// Figma: the Pill component. 10 pixels on each side, 4 above and below, 5
/// between the icon and the text, fully round. With a line of 18 pixels it is 26
/// pixels high.
///
/// ```dart
/// StatusPill.success(text: 'Linked')
/// ```
///
/// The green pill with a check icon is [StatusPill.success] ("Connected",
/// "Linked", "Email verified"). Figma has no pill for a problem, so the Server
/// card makes its own (the error colors of the design with an "x" icon): give
/// the colors and the icon yourself.
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.text,
    required this.background,
    required this.color,
    this.leading,
    this.liveRegion = false,
  });

  /// The green pill with a check icon (Figma: Pill, variant *Friends*).
  factory StatusPill.success({
    Key? key,
    required String text,
    bool liveRegion = false,
  }) {
    return StatusPill(
      key: key,
      text: text,
      background: AppColors.surfaceSuccessTint,
      color: AppColors.statusSuccess,
      leading: const StatusPillIcon(
        'assets/icons/check.svg',
        AppColors.statusSuccess,
      ),
      liveRegion: liveRegion,
    );
  }

  /// The text of the pill.
  final String text;

  /// The color of the pill.
  final Color background;

  /// The color of the text.
  final Color color;

  /// What is before the text: an icon (see [StatusPillIcon]) or a spinner.
  final Widget? leading;

  /// `true` for a result that appears by itself (the result of a test): a
  /// screen reader then says it when it shows.
  final bool liveRegion;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: liveRegion,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 5)],
              // A text that is too long for the space ends with "…" (a genre
              // that someone wrote with a very long name).
              Flexible(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body12Medium.copyWith(color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A 12 x 12 icon for a [StatusPill], painted with [color].
class StatusPillIcon extends StatelessWidget {
  const StatusPillIcon(this.asset, this.color, {super.key});

  /// The SVG file of `assets/icons`.
  final String asset;

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      asset,
      width: 12,
      height: 12,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }
}
