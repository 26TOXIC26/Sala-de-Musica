import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import 'app_button.dart';

/// The services that a user can connect with.
enum SocialProvider {
  google('Google', 'assets/icons/google_logo.svg'),
  facebook('Facebook', 'assets/icons/facebook_logo.svg');

  const SocialProvider(this.title, this.logoAsset);

  /// The name written on the button.
  final String title;

  /// The logo, an SVG file of `assets/icons`.
  final String logoAsset;
}

/// A button to connect with Google or Facebook: a card with the logo and the
/// name.
///
/// Figma: the component "Social button". It is 48 pixels high and as wide as
/// the space it has, so two of them share a row:
///
/// ```dart
/// Row(
///   children: [
///     Expanded(child: SocialButton(provider: SocialProvider.google, onPressed: _google)),
///     SizedBox(width: 12),
///     Expanded(child: SocialButton(provider: SocialProvider.facebook, onPressed: _facebook)),
///   ],
/// )
/// ```
///
/// `onPressed: null` makes it disabled. `isLoading: true` shows a spinner and
/// ignores taps.
class SocialButton extends StatelessWidget {
  const SocialButton({
    super.key,
    required this.provider,
    required this.onPressed,
    this.background,
    this.isLoading = false,
    this.statesController,
  });

  /// Google or Facebook.
  final SocialProvider provider;

  /// What happens on a tap. `null` means: the button is disabled.
  final VoidCallback? onPressed;

  /// The color of the button. `null` is the card color (Register and Log in).
  /// The Welcome page of Figma uses the chip color.
  final Color? background;

  /// `true`: a spinner instead of the text, and taps do nothing.
  final bool isLoading;

  /// Only the style guide uses it (to show the *pressed* look).
  final WidgetStatesController? statesController;

  @override
  Widget build(BuildContext context) {
    return AppButtonBase(
      label: provider.title,
      onPressed: onPressed,
      isLoading: isLoading,
      statesController: statesController,
      iconAsset: provider.logoAsset,
      // The logo of Google has its own 4 colors. The logo of Facebook is one
      // color, the color of the text.
      iconColor: provider == SocialProvider.facebook
          ? AppColors.textPrimary
          : null,
      // Figma: Body/12/Medium.
      textStyle: AppText.body12Medium,
      foreground: AppColors.textPrimary,
      background: background ?? AppColors.surfaceCard,
      height: 48,
      radius: 12,
      fillWidth: true,
      horizontalPadding: 0,
      gap: 10,
    );
  }
}
