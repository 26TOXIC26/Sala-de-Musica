import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import 'google_web_button.dart';
import 'labeled_divider.dart';
import 'social_button.dart';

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

  final VoidCallback? onGoogle;

  final bool isLoading;

  final GoogleWebSignIn? googleWeb;

  final Color dividerColor;

  final double dividerGap;

  final Color? buttonBackground;

  Widget _googleButton() {
    final own = SocialButton(
      provider: SocialProvider.google,
      onPressed: onGoogle,
      isLoading: isLoading,
      background: buttonBackground,
    );
    final web = googleWeb;
    if (web == null || isLoading || onGoogle == null) return own;
    return GoogleWebButton(web: web, fallback: own);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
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
