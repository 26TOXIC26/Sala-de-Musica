import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import 'app_button.dart';

/// The main button of a page: cyan, with dark text.
///
/// Figma: the component "Primary button".
///
/// - [AppButtonSize.large] is the big button ("Create account", "Invite a
///   friend"): 52 pixels high, as wide as the space it has, with a cyan glow.
///   Put it in a `Column` (or in an `Expanded`), not in a bare `Row`.
/// - [AppButtonSize.small] is the small pill ("Accept"): 32 pixels high, as wide
///   as its text.
///
/// ```dart
/// PrimaryButton(label: 'Create account', onPressed: _createAccount)
/// PrimaryButton(label: 'Accept', size: AppButtonSize.small, onPressed: _accept)
/// ```
///
/// `onPressed: null` makes it disabled. `isLoading: true` shows a spinner and
/// ignores taps (use it while the server works).
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.size = AppButtonSize.large,
    this.iconAsset,
    this.gap = 6,
    this.letterSpacing,
    this.isLoading = false,
    this.statesController,
  });

  /// The text of the button.
  final String label;

  /// What happens on a tap. `null` means: the button is disabled.
  final VoidCallback? onPressed;

  /// Big or small.
  final AppButtonSize size;

  /// An SVG file of `assets/icons`, shown on the left of the text.
  final String? iconAsset;

  /// The space between the icon and the text (6 pixels in the component; the
  /// Welcome page of Figma has 8).
  final double gap;

  /// The space between the letters. `null` is the one of the component (none).
  /// The Welcome page of Figma has 0.35 on its button.
  final double? letterSpacing;

  /// `true`: a spinner instead of the text, and taps do nothing.
  final bool isLoading;

  /// Only the style guide uses it (to show the *pressed* look).
  final WidgetStatesController? statesController;

  @override
  Widget build(BuildContext context) {
    final large = size == AppButtonSize.large;

    return AppButtonBase(
      label: label,
      onPressed: onPressed,
      isLoading: isLoading,
      statesController: statesController,
      iconAsset: iconAsset,
      iconColor: AppColors.textOnPrimary,
      gap: gap,
      background: AppColors.actionPrimary,
      foreground: AppColors.textOnPrimary,
      // Figma: Body/14/Semi Bold — 20 (big), Body/12/Semi Bold — 20 (small).
      textStyle:
          (large
                  ? AppText.body14SemiBold.copyWith(height: 20 / 14)
                  : AppText.body12SemiBold)
              .copyWith(letterSpacing: letterSpacing),
      height: large ? 52 : 32,
      radius: large ? 14 : 999,
      fillWidth: large,
      horizontalPadding: large ? 16 : 12,
      // Only the big button has the glow.
      shadows: large ? AppShadows.primaryGlow : const [],
    );
  }
}
