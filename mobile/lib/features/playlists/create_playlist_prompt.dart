import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import 'library_cyan_button.dart';

/// The card at the end of the Library that asks the user to make a playlist: a round
/// picture, *Start a collaborative crate*, two lines under it, and the button
/// *Create Playlist* (Figma `1:2280`, 350 x 236).
///
/// The text field color, corners of 12, 24 inside and 16 between the parts, a very light
/// shadow, everything in the middle. **The picture** is a disc of 56 (the raised color) with
/// a music list of 19 x 14 and, on its bottom right corner (4 outside), a cyan disc of 20
/// with a dark plus. **The words** are at most 280 wide: the title in Plus Jakarta Sans Semi
/// Bold 18 (a line of 24, tracking -0.09), 4 under it two lines in Inter Regular 12 (a line
/// of 18, soft). **The button** is as wide as the card inside.
///
/// Figma also draws a light shadow *inside* the disc; the app does not (like the photos of
/// the Events cards).
///
/// On a wide page the card can be much wider than 350: give [buttonMaxWidth] there, so the
/// button stays a button in the middle of the card instead of a long bar.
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

  /// What the button does. `null` means that it does nothing yet (5.7 opens the sheet).
  final VoidCallback? onCreate;

  /// The widest that the button gets, in the middle of the card. `null`: as wide as the
  /// card inside (Figma).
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
                      // Plus Jakarta Sans Semi Bold 18, a line of 24.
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

/// The round picture above the title: a disc of 56 with a list of music, and a small cyan
/// disc with a plus on its bottom right corner.
class _RecordMotif extends StatelessWidget {
  const _RecordMotif();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 56,
      height: 56,
      child: Stack(
        // The small disc is 4 outside of the big one.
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
