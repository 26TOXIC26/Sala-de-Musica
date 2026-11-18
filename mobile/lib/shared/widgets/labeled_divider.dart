import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

class LabeledDivider extends StatelessWidget {
  const LabeledDivider({
    super.key,
    required this.label,
    this.color = AppColors.textSoft,
    this.gap = 14,
  });

  final String label;

  final Color color;

  final double gap;

  @override
  Widget build(BuildContext context) {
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
          style: AppText.label.copyWith(color: color, height: 15 / 12),
        ),
        SizedBox(width: gap),
        rule,
      ],
    );
  }
}
