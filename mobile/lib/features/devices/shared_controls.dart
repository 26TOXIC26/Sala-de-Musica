import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../data/device.dart';
import 'devices_buttons.dart';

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
