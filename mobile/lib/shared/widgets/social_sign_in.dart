import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import 'google_web_button.dart';
import 'labeled_divider.dart';
import 'social_button.dart';

/// The line "OR CONNECT WITH" and the Google button under it.
///
/// Figma: the "Social sign in" frame of Register and Log in has a Google and a
/// Facebook button side by side. We show only Google, as wide as the space it
/// has (decision D2: there is no Facebook sign-in behind the other button). The
/// block is 83 pixels high like in Figma: the line, 20 pixels, and the 48-pixel
/// button.
///
/// ```dart
/// SocialSignIn(onGoogle: _google)
/// ```
///
/// While the sign-in works, give `isLoading: true`: the button shows a spinner,
/// and give `null` as the action so the button ignores taps.
///
/// On the web the Google button is the one that Google draws (a button of our own
/// cannot start the sign-in there). Give [googleWeb] to get it: it shows only when
/// nothing works and the Google button is active; the rest of the time our own
/// button is shown (pale, or with its spinner).
///
/// The Welcome page of Figma draws it a little differently (a quieter text, 16
/// pixels around it, and a darker button): [dividerColor], [dividerGap] and
/// [buttonBackground] are for that.
class SocialSignIn extends StatelessWidget {
  const SocialSignIn({
    super.key,
    required this.onGoogle,
    this.isLoading = false,
    this.googleWeb,
    this.dividerColor = AppColors.textSoft,
    this.dividerGap = 14,
    this.buttonBackground,
  });

  /// What happens on a tap on the Google button. `null` disables it.
  final VoidCallback? onGoogle;

  /// `true` while the sign-in works: the button shows a spinner.
  final bool isLoading;

  /// The Google button of the web (see [GoogleWebSignIn]). `null` on a phone, and
  /// when there is no real Google sign-in.
  final GoogleWebSignIn? googleWeb;

  /// The color of the text of the line (see [LabeledDivider]).
  final Color dividerColor;

  /// The space between that text and the lines.
  final double dividerGap;

  /// The color of the button. `null` is the card color.
  final Color? buttonBackground;

  /// Our own Google button, or the one that Google draws on the web.
  Widget _googleButton() {
    final own = SocialButton(
      provider: SocialProvider.google,
      onPressed: onGoogle,
      isLoading: isLoading,
      background: buttonBackground,
    );
    final web = googleWeb;
    // Google's button cannot be pale or show a spinner, so it only shows when the
    // user can really use it: nothing works, and the Google button is active.
    if (web == null || isLoading || onGoogle == null) return own;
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
        _googleButton(),
      ],
    );
  }
}
