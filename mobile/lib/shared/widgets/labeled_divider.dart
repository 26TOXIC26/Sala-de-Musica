import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

/// A thin line with a short text in the middle, like
/// `———— OR CONNECT WITH ————`.
///
/// Figma: the "Divider" row above the social buttons of the Register and Log in
/// pages. It is as wide as the space it has, and 15 pixels high.
///
/// Figma types the text in capital letters, so [label] must be in capital
/// letters too: `LabeledDivider(label: 'OR CONNECT WITH')`.
///
/// The Welcome page of Figma draws it a little differently (a quieter text and
/// 16 pixels of space instead of 14): [color] and [gap] are for that.
class LabeledDivider extends StatelessWidget {
  const LabeledDivider({
    super.key,
    required this.label,
    this.color = AppColors.textSoft,
    this.gap = 14,
  });

  /// The text in the middle.
  final String label;

  /// The color of the text.
  final Color color;

  /// The space between the text and each line.
  final double gap;

  @override
  Widget build(BuildContext context) {
    // The line on each side: 1 pixel high, and it takes all the space that the
    // text leaves.
    final rule = Expanded(
      child: ColoredBox(
        color: AppColors.surfaceRaised,
        child: const SizedBox(height: 1),
      ),
    );

    return Row(
      children: [
        rule,
        SizedBox(width: gap),
        Text(
          label,
          // Figma: "Label/12/Medium — Auto tracking 0.6". "Auto" gives a line
          // of 15 pixels for a text of 12.
          style: AppText.label.copyWith(color: color, height: 15 / 12),
        ),
        SizedBox(width: gap),
        rule,
      ],
    );
  }
}
