import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import 'labeled_divider.dart';
import 'social_button.dart';

/// The line "OR CONNECT WITH" and the Google and Facebook buttons under it.
///
/// Figma: the "Social sign in" frame of Register and Log in: 20 pixels between
/// the line and the buttons, 12 pixels between the two buttons. It is 83 pixels
/// high and as wide as the space it has.
///
/// ```dart
/// SocialSignIn(onGoogle: _google, onFacebook: _facebook)
/// ```
///
/// The Welcome page of Figma draws it a little differently (a quieter text, 16
/// pixels around it, and darker buttons): [dividerColor], [dividerGap] and
/// [buttonBackground] are for that.
class SocialSignIn extends StatelessWidget {
  const SocialSignIn({
    super.key,
    required this.onGoogle,
    required this.onFacebook,
    this.dividerColor = AppColors.textSoft,
    this.dividerGap = 14,
    this.buttonBackground,
  });

  /// What happens on a tap on the Google button.
  final VoidCallback onGoogle;

  /// What happens on a tap on the Facebook button.
  final VoidCallback onFacebook;

  /// The color of the text of the line (see [LabeledDivider]).
  final Color dividerColor;

  /// The space between that text and the lines.
  final double dividerGap;

  /// The color of the 2 buttons. `null` is the card color.
  final Color? buttonBackground;

  @override
  Widget build(BuildContext context) {
    return Column(
      // Only as high as the line and the buttons need (83 pixels).
      mainAxisSize: MainAxisSize.min,
      children: [
        LabeledDivider(
          label: 'OR CONNECT WITH',
          color: dividerColor,
          gap: dividerGap,
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: SocialButton(
                provider: SocialProvider.google,
                onPressed: onGoogle,
                background: buttonBackground,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SocialButton(
                provider: SocialProvider.facebook,
                onPressed: onFacebook,
                background: buttonBackground,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
