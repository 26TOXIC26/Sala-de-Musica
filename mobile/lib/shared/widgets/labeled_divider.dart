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
class LabeledDivider extends StatelessWidget {
  const LabeledDivider({super.key, required this.label});

  /// The text in the middle.
  final String label;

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
        const SizedBox(width: 14),
        Text(
          label,
          // Figma: "Label/12/Medium — Auto tracking 0.6". "Auto" gives a line
          // of 15 pixels for a text of 12.
          style: AppText.label.copyWith(
            color: AppColors.textSoft,
            height: 15 / 12,
          ),
        ),
        const SizedBox(width: 14),
        rule,
      ],
    );
  }
}
