import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../data/device.dart';
import 'devices_buttons.dart';

/// The last row of the card of a device that a friend gave to the user: what the user
/// may do on the left, and the buttons of that on the right (*Play* or *Pause* for
/// `PLAYBACK` and `FULL`, *Choose a song* for `SONGS` and `FULL`).
///
/// Not drawn in Figma: the buttons have the look of *Revoke* (`1:2413`), 8 apart; the
/// words are the small line of the cards (Inter Regular 12, a line of 18, soft). A
/// button without an action is pale: the device is not connected, or a command is on
/// its way.
class SharedControls extends StatelessWidget {
  const SharedControls({
    super.key,
    required this.scope,
    required this.playing,
    required this.onPlay,
    required this.onPause,
    required this.onChooseSong,
  });

  final DeviceScope scope;

  /// The device plays now: the button says *Pause*.
  final bool playing;

  final VoidCallback? onPlay;
  final VoidCallback? onPause;
  final VoidCallback? onChooseSong;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              scope.words,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.body12.copyWith(
                letterSpacing: 0.12,
                color: AppColors.textSoft,
              ),
            ),
          ),
          if (scope.allowsPlayback) ...[
            const SizedBox(width: 8),
            playing
                ? DeviceActionButton(
                    label: 'Pause',
                    iconAsset: 'assets/icons/pause_14.svg',
                    onPressed: onPause,
                  )
                : DeviceActionButton(
                    label: 'Play',
                    iconAsset: 'assets/icons/play_14.svg',
                    onPressed: onPlay,
                  ),
          ],
          if (scope.allowsSongs) ...[
            const SizedBox(width: 8),
            DeviceActionButton(
              label: 'Choose a song',
              iconAsset: 'assets/icons/music_note_13.svg',
              onPressed: onChooseSong,
            ),
          ],
        ],
      ),
    );
  }
}

/// A small button of a card with the look of *Revoke*: the raised color, corners of 8,
/// 12 at the sides and 6 above and under, a light lift, an icon of 11 (in the light
/// text color) and the word, 4 apart.
class DeviceActionButton extends StatelessWidget {
  const DeviceActionButton({
    super.key,
    required this.label,
    required this.iconAsset,
    required this.onPressed,
  });

  final String label;
  final String iconAsset;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return DevicesTapArea(
      label: label,
      onPressed: onPressed,
      radius: 8,
      color: AppColors.surfaceRaised,
      shadows: AppShadows.buttonLift,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset(
              iconAsset,
              height: 11,
              colorFilter: const ColorFilter.mode(
                AppColors.textPrimary,
                BlendMode.srcIn,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: RescanButton.smallMedium.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
