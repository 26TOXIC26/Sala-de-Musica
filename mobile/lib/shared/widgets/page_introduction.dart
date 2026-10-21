import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

/// The big title and the short text under it, at the top of a page of the
/// account (*Join the room*, *Forgot your password?*).
///
/// Figma: the "Introduction" frame: the title (Title/28/SemiBold) with its last
/// word in the italic style and the cyan color, 10 pixels of space, and the text
/// (Body/14/Regular in the soft color). Some pages have only the title (*Welcome
/// back*, *A fresh start*): then leave [copy] out.
///
/// ```dart
/// PageIntroduction(
///   title: 'Join the ',
///   accent: 'room',
///   copy: 'Create an account to vote on tracks and build playlists with friends.',
/// )
/// PageIntroduction(title: 'Welcome ', accent: 'back')
/// ```
///
/// [title] is the first part of the title, with the space at its end. [accent]
/// is the word in italic and cyan. Both texts are on the left, and as wide as
/// the space they have.
class PageIntroduction extends StatelessWidget {
  const PageIntroduction({
    super.key,
    required this.title,
    required this.accent,
    this.copy,
  });

  /// The first part of the title, for example `Join the ` (with the space).
  final String title;

  /// The last word of the title, in italic and cyan, for example `room`.
  final String accent;

  /// The short text under the title. `null` means: only the title.
  final String? copy;

  @override
  Widget build(BuildContext context) {
    return Column(
      // As high as the texts, and not as high as the space it is given.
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
