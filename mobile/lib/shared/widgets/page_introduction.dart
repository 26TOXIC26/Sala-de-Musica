import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

class PageIntroduction extends StatelessWidget {
  const PageIntroduction({
    super.key,
    required this.title,
    required this.accent,
    this.copy,
  });

  final String title;

  final String accent;

  final String? copy;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            style: AppText.title28,
            children: [
              TextSpan(text: title),
              TextSpan(
                text: accent,
                style: AppText.title28Italic.copyWith(
                  color: AppColors.actionPrimary,
                ),
              ),
            ],
          ),
        ),
        if (copy != null) ...[
          const SizedBox(height: 10),
          Text(
            copy!,
            style: AppText.body14.copyWith(color: AppColors.textSoft),
          ),
        ],
      ],
    );
  }
}
