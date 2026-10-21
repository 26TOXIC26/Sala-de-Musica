import 'package:flutter/material.dart';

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
class SocialSignIn extends StatelessWidget {
  const SocialSignIn({
    super.key,
    required this.onGoogle,
    required this.onFacebook,
  });

  /// What happens on a tap on the Google button.
  final VoidCallback onGoogle;

  /// What happens on a tap on the Facebook button.
  final VoidCallback onFacebook;

  @override
  Widget build(BuildContext context) {
    return Column(
      // Only as high as the line and the buttons need (83 pixels).
      mainAxisSize: MainAxisSize.min,
      children: [
        const LabeledDivider(label: 'OR CONNECT WITH'),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: SocialButton(
                provider: SocialProvider.google,
                onPressed: onGoogle,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SocialButton(
                provider: SocialProvider.facebook,
                onPressed: onFacebook,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
