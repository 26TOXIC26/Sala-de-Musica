import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';

/// The three buttons of the Home page: *Join Event*, *Create Room* and *New Playlist*.
///
/// Figma: *Quick Action Pill Modular Grid* (`1:821`), 350 x 81: three tiles 4 apart and
/// as wide as each other, each the chip color with corners of 12, 12 above and under, a
/// round of 36 and 6 under it the word (Inter Medium 12, a line of 15, tracking 0.24, in
/// the middle). The middle round is cyan with a dark *plus in a circle* and a small cyan
/// glow; the two others are the raised color with a cyan door and a light cyan list.
///
/// On a wide page (bonus VI.1) the tiles can sit beside a higher card: with [stretch] they
/// take the whole height that they get, their round and word in the middle.
class QuickActions extends StatelessWidget {
  const QuickActions({
    super.key,
    this.onJoinEvent,
    this.onCreateRoom,
    this.onNewPlaylist,
    this.stretch = false,
  });

  final VoidCallback? onJoinEvent;
  final VoidCallback? onCreateRoom;
  final VoidCallback? onNewPlaylist;

  /// `true`: the tiles are as high as the space (which must have a height: a row of equal
  /// parts); `false`: they are as high as their content (81), as in Figma.
  final bool stretch;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: stretch
          ? CrossAxisAlignment.stretch
          : CrossAxisAlignment.center,
      children: [
        Expanded(
          child: _Tile(
            label: 'Join Event',
            iconAsset: 'assets/icons/door_14.svg',
            iconHeight: 13.5,
            iconColor: AppColors.accentCyan,
            onPressed: onJoinEvent,
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: _Tile(
            label: 'Create Room',
            iconAsset: 'assets/icons/circle_plus_15.svg',
            iconHeight: 15,
            iconColor: AppColors.textOnPrimary,
            primary: true,
            onPressed: onCreateRoom,
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: _Tile(
            label: 'New Playlist',
            iconAsset: 'assets/icons/list_plus_14.svg',
            iconHeight: 10.5,
            iconColor: AppColors.statusWarning,
            onPressed: onNewPlaylist,
          ),
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.label,
    required this.iconAsset,
    required this.iconHeight,
    required this.iconColor,
    this.primary = false,
    required this.onPressed,
  });

  final String label;
  final String iconAsset;
  final double iconHeight;
  final Color iconColor;

  /// The cyan round with a glow (*Create Room*).
  final bool primary;

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(12);
    return Semantics(
      button: true,
      label: label,
      onTap: onPressed,
      excludeSemantics: true,
      child: Material(
        color: AppColors.surfaceChip,
        borderRadius: radius,
        child: InkWell(
          onTap: onPressed,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              // In the middle of a tile that is higher than its content (see
              // QuickActions.stretch); on a phone there is no free room, so no change.
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 36,
                  height: 36,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: primary
                          ? AppColors.actionPrimary
                          : AppColors.surfaceRaised,
                      shape: BoxShape.circle,
                      boxShadow: primary ? AppShadows.quickActionGlow : null,
                    ),
                    child: Center(
                      child: SvgPicture.asset(
                        iconAsset,
                        height: iconHeight,
                        colorFilter: ColorFilter.mode(
                          iconColor,
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body12Medium.copyWith(
                    height: 15 / 12,
                    letterSpacing: 0.24,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
