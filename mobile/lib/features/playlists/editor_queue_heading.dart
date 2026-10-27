import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

/// The line over the list of songs of the editor: *QUEUE ORDER* on the left and the hint
/// *Press & drag handles to reorder* on the right.
///
/// Figma: the Container `1:84`: 20 high (a line of 16 and 4 under it); both texts are Inter
/// Medium 12 (a line of 16) in the soft color; the first has a tracking of 0.6, the hint 0.24.
class EditorQueueHeading extends StatelessWidget {
  const EditorQueueHeading({
    super.key,
    this.title = 'QUEUE ORDER',
    this.hint = 'Press & drag handles to reorder',
  });

  final String title;

  /// The words on the right. An empty hint draws nothing there (a list that cannot be
  /// moved).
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
