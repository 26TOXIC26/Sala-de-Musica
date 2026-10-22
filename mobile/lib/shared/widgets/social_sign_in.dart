import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import 'google_web_button.dart';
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
/// While one sign-in works, give `loading: SocialProvider.google`: that button
/// shows a spinner, and give `null` as the 2 actions so the buttons ignore taps.
///
/// On the web the Google button is the one that Google draws (a button of our own
/// cannot start the sign-in there). Give [googleWeb] to get it: it shows only when
/// nothing works and the Google button is active; the rest of the time our own
/// button is shown (pale, or with its spinner).
///
/// The Welcome page of Figma draws it a little differently (a quieter text, 16
/// pixels around it, and darker buttons): [dividerColor], [dividerGap] and
/// [buttonBackground] are for that.
class SocialSignIn extends StatelessWidget {
  const SocialSignIn({
    super.key,
    required this.onGoogle,
    required this.onFacebook,
    this.loading,
    this.googleWeb,
    this.dividerColor = AppColors.textSoft,
    this.dividerGap = 14,
    this.buttonBackground,
  });

  /// What happens on a tap on the Google button. `null` disables it.
  final VoidCallback? onGoogle;

  /// What happens on a tap on the Facebook button. `null` disables it.
  final VoidCallback? onFacebook;

  /// The provider whose button shows a spinner (it works at this moment), or
  /// `null` when nothing works.
  final SocialProvider? loading;

  /// The Google button of the web (see [GoogleWebSignIn]). `null` on a phone, and
  /// when there is no real Google sign-in.
  final GoogleWebSignIn? googleWeb;

  /// The color of the text of the line (see [LabeledDivider]).
  final Color dividerColor;

  /// The space between that text and the lines.
  final double dividerGap;

  /// The color of the 2 buttons. `null` is the card color.
  final Color? buttonBackground;

  /// Our own Google button, or the one that Google draws on the web.
  Widget _googleButton() {
    final own = SocialButton(
      provider: SocialProvider.google,
      onPressed: onGoogle,
      isLoading: loading == SocialProvider.google,
      background: buttonBackground,
    );
    final web = googleWeb;
    // Google's button cannot be pale or show a spinner, so it only shows when the
    // user can really use it: nothing works, and the Google button is active.
    if (web == null || loading != null || onGoogle == null) return own;
    return GoogleWebButton(web: web, fallback: own);
  }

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
            Expanded(child: _googleButton()),
            const SizedBox(width: 12),
            Expanded(
              child: SocialButton(
                provider: SocialProvider.facebook,
                onPressed: onFacebook,
                isLoading: loading == SocialProvider.facebook,
                background: buttonBackground,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
