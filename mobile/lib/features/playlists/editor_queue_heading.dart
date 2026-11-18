import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

class EditorQueueHeading extends StatelessWidget {
  const EditorQueueHeading({
    super.key,
    this.title = 'QUEUE ORDER',
    this.hint = 'Press & drag handles to reorder',
  });

  final String title;

  final String hint;

  @override
  Widget build(BuildContext context) {
    final style = AppText.body12Medium.copyWith(
      color: AppColors.textSoft,
      height: 16 / 12,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, maxLines: 1, style: style.copyWith(letterSpacing: 0.6)),
          if (hint.isNotEmpty) ...[
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                hint,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: style.copyWith(letterSpacing: 0.24),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
