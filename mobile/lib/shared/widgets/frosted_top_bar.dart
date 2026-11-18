import 'dart:ui';

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../features/profile/my_profile_button.dart';
import 'app_top_bar.dart';

class FrostedTopBar extends StatelessWidget {
  const FrostedTopBar({
    super.key,
    required this.title,
    required this.onClose,
    this.onProfile,
    this.contentMaxWidth,
  });

  final String title;

  final VoidCallback onClose;

  final VoidCallback? onProfile;

  final double? contentMaxWidth;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(boxShadow: AppShadows.playerHeader),
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: ColoredBox(
            color: AppColors.backgroundPage.withValues(alpha: 0.85),
            child: SafeArea(
              bottom: false,
              child: AppTopBar(
                title: title,
                titleStyle: AppText.title18.copyWith(
                  height: 24 / 18,
                  letterSpacing: -0.09,
                ),
                backIconAsset: 'assets/icons/chevron_down.svg',
                backLabel: 'Close',
                onBack: onClose,
                trailing: onProfile == null
                    ? null
                    : MyProfileButton(onPressed: onProfile!),
                contentMaxWidth: contentMaxWidth,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
