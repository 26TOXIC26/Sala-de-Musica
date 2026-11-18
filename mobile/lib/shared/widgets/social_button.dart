import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import 'app_button.dart';

enum SocialProvider {
  google('Google', 'assets/icons/google_logo.svg');

  const SocialProvider(this.title, this.logoAsset);

  final String title;

  final String logoAsset;
}

class SocialButton extends StatelessWidget {
  const SocialButton({
    super.key,
    required this.provider,
    required this.onPressed,
    this.background,
    this.isLoading = false,
    this.statesController,
  });

  final SocialProvider provider;

  final VoidCallback? onPressed;

  final Color? background;

  final bool isLoading;

  final WidgetStatesController? statesController;

  @override
  Widget build(BuildContext context) {
    return AppButtonBase(
      label: provider.title,
      onPressed: onPressed,
      isLoading: isLoading,
      statesController: statesController,
      iconAsset: provider.logoAsset,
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
