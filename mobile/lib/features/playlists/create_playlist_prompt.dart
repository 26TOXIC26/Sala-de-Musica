import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import 'library_cyan_button.dart';

class CreatePlaylistPrompt extends StatelessWidget {
  const CreatePlaylistPrompt({
    super.key,
    this.title = 'Start a collaborative crate',
    this.message =
        'Invite friends to co-curate in real time, cast live voting rights, '
        'and sync across nearby speakers.',
    this.onCreate,
    this.buttonMaxWidth,
  });

  final String title;
  final String message;

  final VoidCallback? onCreate;

  final double? buttonMaxWidth;

  @override
  Widget build(BuildContext context) {
    final button = LibraryCyanButton(
      label: 'Create Playlist',
      iconAsset: 'assets/icons/user_plus_18.svg',
      iconSize: const Size(18, 12),
      horizontalPadding: 24,
      expanded: true,
      onPressed: onCreate,
    );
    final maxWidth = buttonMaxWidth;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceTextField,
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppShadows.subtle,
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: _RecordMotif()),
            const SizedBox(height: 16),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 280),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: AppText.title18.copyWith(
                        height: 24 / 18,
                        letterSpacing: -0.09,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: AppText.body12.copyWith(
                        color: AppColors.textSoft,
                        letterSpacing: 0.12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (maxWidth == null)
              button
            else
              Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  child: button,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RecordMotif extends StatelessWidget {
  const _RecordMotif();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 56,
      height: 56,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          DecoratedBox(
            decoration: const BoxDecoration(
              color: AppColors.surfaceRaised,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: SvgPicture.asset(
                'assets/icons/list_music_19.svg',
                width: 19,
                height: 14,
                colorFilter: const ColorFilter.mode(
                  AppColors.actionPrimary,
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),
          Positioned(
            right: -4,
            bottom: -4,
            child: SizedBox(
              width: 20,
              height: 20,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.actionPrimary,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: SvgPicture.asset(
                    'assets/icons/plus_7.svg',
                    width: 7,
                    height: 7,
                    colorFilter: const ColorFilter.mode(
                      AppColors.textOnPrimary,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
