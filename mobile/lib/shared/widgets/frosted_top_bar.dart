import 'dart:ui';

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../features/profile/my_profile_button.dart';
import 'app_top_bar.dart';

/// The top bar of a page that scrolls **under** it: the page color at 85% over a
/// blur, 64 high (and the notch), a shadow under it, a down arrow on the left that
/// closes the page, `MUSIC ROOM` and the [title] in the middle, and the round
/// profile button on the right when [onProfile] is given.
///
/// Figma: the header of *Now Playing* (`1:2080`) and of *Create Room* (`1:1342`),
/// the same one. Put it in a `Stack`, over the page.
class FrostedTopBar extends StatelessWidget {
  const FrostedTopBar({
    super.key,
    required this.title,
    required this.onClose,
    this.onProfile,
    this.contentMaxWidth,
  });

  /// The name of the page.
  final String title;

  /// What the down arrow does.
  final VoidCallback onClose;

  /// What the profile button does. `null` means: no button.
  final VoidCallback? onProfile;

  /// The width of the content column of the page on a wide window: the buttons
  /// stand at its edges (see [AppTopBar.contentMaxWidth]). The blur keeps the
  /// whole width.
  final double? contentMaxWidth;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      // The shadow is outside of the clip below, so the clip does not cut it.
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
                // Figma: Plus Jakarta Sans SemiBold 18, a line of 24, spacing -0.09.
                titleStyle: AppText.title18.copyWith(
                  height: 24 / 18,
                  letterSpacing: -0.09,
                ),
                // The arrow points down: the page goes back down to where it came from.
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
