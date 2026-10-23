import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

/// The 3 looks of a [SmallPillButton].
enum SmallPillKind {
  /// Cyan, with dark text (*Accept*).
  primary,

  /// The dark chip color, with light text (*Reject*).
  chip,

  /// No fill, a line of 1 pixel and the text in cyan (*Add friend*).
  outline,
}

/// A small round button, 32 high, as wide as its text (*Accept*, *Reject*, *Add
/// friend*).
///
/// Figma: the buttons of the request rows and of the people rows. 12 pixels at
/// each side of the text (Inter, 12, with a line of 20), fully round.
///
/// ```dart
/// SmallPillButton(label: 'Accept', kind: SmallPillKind.primary, onPressed: accept)
/// ```
///
/// `onPressed: null` makes it pale (40%), like the other buttons of the app.
class SmallPillButton extends StatelessWidget {
  const SmallPillButton({
    super.key,
    required this.label,
    required this.kind,
    required this.onPressed,
  });

  final String label;
  final SmallPillKind kind;

  /// What happens on a tap. `null` means: the button is disabled.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final (background, color, weight) = switch (kind) {
      SmallPillKind.primary => (
        AppColors.accentCyan,
        AppColors.textOnPrimary,
        FontWeight.w600,
      ),
      SmallPillKind.chip => (
        AppColors.surfaceChip,
        AppColors.textPrimary,
        FontWeight.w500,
      ),
      SmallPillKind.outline => (
        // No fill (the cyan with no opacity: the theme rules keep colors in AppColors).
        AppColors.accentCyan.withValues(alpha: 0),
        AppColors.accentCyan,
        FontWeight.w600,
      ),
    };
    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: Opacity(
        opacity: onPressed == null ? 0.4 : 1,
        child: Material(
          color: background,
          shape: StadiumBorder(
            side: kind == SmallPillKind.outline
                ? const BorderSide(color: AppColors.accentCyan)
                : BorderSide.none,
          ),
          child: InkWell(
            onTap: onPressed,
            customBorder: const StadiumBorder(),
            child: SizedBox(
              height: 32,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    label,
                    maxLines: 1,
                    // Figma: Inter 12 with a line of 20.
                    style: AppText.body12Medium.copyWith(
                      height: 20 / 12,
                      fontWeight: weight,
                      color: color,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
