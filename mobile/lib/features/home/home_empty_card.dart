import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/small_pill_button.dart';

/// What a part of the Home page shows when it has nothing (no live room, no public
/// playlist): a card with a teal icon in a rounded square, the sentence, a short line that
/// says what to do, and a small button that does it.
///
/// It replaces the plain gray box with one sentence. It is as high as its content (116 on a
/// phone, the button under the words; 76 on a wide page, the button at the right end),
/// and the button uses what the app already does (*Create Room*, *New Playlist*): nothing is
/// made up.
class HomeEmptyCard extends StatelessWidget {
  const HomeEmptyCard({
    super.key,
    required this.iconAsset,
    required this.message,
    required this.hint,
    required this.actionLabel,
    required this.onAction,
  });

  /// The SVG file of the icon (20 high, teal).
  final String iconAsset;

  /// What is empty, as a sentence (*No rooms are live or coming up right now.*).
  final String message;

  /// What the user can do, as a short line.
  final String hint;

  /// The words of the small button, and what it does.
  final String actionLabel;
  final VoidCallback? onAction;

  /// The width from which the button goes to the right end of the card (a phone keeps it
  /// under the words).
  static const double wideMinWidth = 560;

  @override
  Widget build(BuildContext context) {
    final action = SmallPillButton(
      label: actionLabel,
      kind: SmallPillKind.outline,
      onPressed: onAction,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide =
            constraints.hasBoundedWidth && constraints.maxWidth >= wideMinWidth;
        final words = Column(
          // As high as its words, also in a place with a height (a Column asks for all
          // the height that it can get).
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message,
              style: AppText.body14Medium.copyWith(
                height: 20 / 14,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              hint,
              style: AppText.body12.copyWith(
                height: 18 / 12,
                letterSpacing: 0.12,
                color: AppColors.textSoft,
              ),
            ),
            // On a phone the button is under the words.
            if (!wide) ...[const SizedBox(height: 12), action],
          ],
        );
        return DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfaceChip,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: wide
                  ? CrossAxisAlignment.center
                  : CrossAxisAlignment.start,
              children: [
                _IconSquare(asset: iconAsset),
                const SizedBox(width: 14),
                Expanded(child: words),
                if (wide) ...[const SizedBox(width: 16), action],
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The icon, in a rounded square with a thin teal line and a teal tint.
class _IconSquare extends StatelessWidget {
  const _IconSquare({required this.asset});

  final String asset;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: 44,
        height: 44,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfaceTealTint,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.actionPrimary.withValues(alpha: 0.25),
            ),
          ),
          child: Center(
            child: SvgPicture.asset(
              asset,
              height: 20,
              colorFilter: const ColorFilter.mode(
                AppColors.accentCyan,
                BlendMode.srcIn,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
