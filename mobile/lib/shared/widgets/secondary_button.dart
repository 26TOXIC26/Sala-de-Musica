import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import 'app_button.dart';

/// The 5 looks of the secondary button. Each one has its own size, like in
/// Figma.
enum SecondaryButtonKind {
  /// A small dark pill ("Reject", "Test connection", "Use default").
  chip,

  /// A small pill with a cyan line and cyan text ("Follow").
  outline,

  /// A big button with a line and text in the error color, for a risky action
  /// ("Log out"). It usually has an icon.
  danger,

  /// A big button that looks like a card, for a row of a list ("Change server
  /// address").
  card,

  /// A button of 40 pixels with small round corners and a light shadow, as wide
  /// as the space it has ("Edit Profile" and "Privacy Controls" in the Profile
  /// card).
  compact,
}

/// The quiet button: it is next to the main action, or alone for a small thing.
///
/// Figma: the component "Secondary button".
///
/// ```dart
/// SecondaryButton(label: 'Reject', onPressed: _reject)
/// SecondaryButton(
///   kind: SecondaryButtonKind.danger,
///   label: 'Log out',
///   iconAsset: 'assets/icons/log_out.svg',
///   onPressed: _logOut,
/// )
/// ```
///
/// The small kinds are as wide as their text. The big kinds are as wide as the
/// space they have (put them in a `Column`, not in a bare `Row`).
///
/// `onPressed: null` makes it disabled. `isLoading: true` shows a spinner and
/// ignores taps.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = SecondaryButtonKind.chip,
    this.iconAsset,
    this.iconColor,
    this.gap = 6,
    this.letterSpacing,
    this.isLoading = false,
    this.statesController,
  });

  /// The text of the button.
  final String label;

  /// What happens on a tap. `null` means: the button is disabled.
  final VoidCallback? onPressed;

  /// Which look: [SecondaryButtonKind.chip] is the default.
  final SecondaryButtonKind kind;

  /// An SVG file of `assets/icons`, shown on the left of the text. It takes
  /// the color of the text, or [iconColor].
  final String? iconAsset;

  /// The color of the icon. `null` is the color of the text. (On the Welcome
  /// page of Figma the envelope is a little softer than the text.)
  final Color? iconColor;

  /// The space between the icon and the text (6 pixels in the component; the
  /// Welcome page of Figma has 8).
  final double gap;

  /// The space between the letters. `null` is the one of the component (none).
  /// The Welcome page of Figma has 0.14 on its button.
  final double? letterSpacing;

  /// `true`: a spinner instead of the text, and taps do nothing.
  final bool isLoading;

  /// Only the style guide uses it (to show the *pressed* look).
  final WidgetStatesController? statesController;

  @override
  Widget build(BuildContext context) {
    switch (kind) {
      case SecondaryButtonKind.chip:
        return _build(
          // Figma: Body/12/Medium — 20.
          textStyle: AppText.body12Medium.copyWith(height: 20 / 12),
          foreground: AppColors.textPrimary,
          background: AppColors.surfaceChip,
          size: AppButtonSize.small,
        );
      case SecondaryButtonKind.outline:
        return _build(
          // Figma: Body/12/Semi Bold — 20.
          textStyle: AppText.body12SemiBold,
          foreground: AppColors.actionPrimary,
          background: AppColors.surfaceTransparent,
          border: AppColors.actionPrimary,
          size: AppButtonSize.small,
        );
      case SecondaryButtonKind.danger:
        return _build(
          // Figma: Body/14/Semi Bold — 20.
          textStyle: AppText.body14SemiBold.copyWith(height: 20 / 14),
          foreground: AppColors.textError,
          background: AppColors.surfaceTransparent,
          border: AppColors.textError,
          size: AppButtonSize.large,
        );
      case SecondaryButtonKind.card:
        return _build(
          // Figma: Body/14/Medium — 20. This one is 50 pixels high in Figma,
          // not 52 like the other big buttons.
          textStyle: AppText.body14Medium.copyWith(height: 20 / 14),
          foreground: AppColors.textPrimary,
          background: AppColors.surfaceCard,
          size: AppButtonSize.large,
          height: 50,
        );
      case SecondaryButtonKind.compact:
        return _build(
          // Figma: Body/14/Semi Bold — 20.
          textStyle: AppText.body14SemiBold.copyWith(height: 20 / 14),
          foreground: AppColors.textPrimary,
          background: AppColors.surfaceCard,
          size: AppButtonSize.large,
          height: 40,
          radius: 8,
          // The text and the icon are centered; Figma has only about 10 pixels
          // at the sides of the longest button (*Privacy Controls*).
          horizontalPadding: 8,
          shadows: AppShadows.subtle,
        );
    }
  }

  Widget _build({
    required TextStyle textStyle,
    required Color foreground,
    required Color background,
    required AppButtonSize size,
    Color? border,
    double? height,
    double? radius,
    double? horizontalPadding,
    List<BoxShadow> shadows = const [],
  }) {
    final large = size == AppButtonSize.large;

    return AppButtonBase(
      label: label,
      onPressed: onPressed,
      isLoading: isLoading,
      statesController: statesController,
      iconAsset: iconAsset,
      iconColor: iconColor ?? foreground,
      gap: gap,
      textStyle: textStyle.copyWith(letterSpacing: letterSpacing),
      foreground: foreground,
      background: background,
      border: border,
      height: height ?? (large ? 52 : 32),
      radius: radius ?? (large ? 14 : 999),
      shadows: shadows,
      fillWidth: large,
      horizontalPadding: horizontalPadding ?? (large ? 16 : 12),
    );
  }
}
