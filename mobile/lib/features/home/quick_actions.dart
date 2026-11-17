import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/pressable_surface.dart';

/// The three buttons of the Home page: *Join Event*, *Create Room* and *New Playlist*.
///
/// Figma: *Quick Action Pill Modular Grid* (`1:821`): three tiles 4 apart and as wide as each
/// other. Refined for Sala de Musica: every tile is a surface with a thin line, an icon in a
/// rounded square (16 above and under it in the tile), and the word under it. The three tiles
/// have the same size and the same weight; **Create Room is the main action**, so its icon is
/// a solid teal square with a soft glow, and its tile has a teal tint and a teal line. A tile
/// gets lighter under the mouse, a little smaller while it is pressed, and shows the teal
/// ring for the keyboard ([PressableSurface]).
///
/// **A wide page** ([wide]: the tiles have room): each tile lies down, the icon on the left
/// and, beside it, the word and a short line that says what the button does. The page decides
/// it from the room that it gives to the three tiles ([wideMinWidth] at least), never from
/// the window. (The widget does not measure itself: the wide page puts it in an
/// `IntrinsicHeight`, and a `LayoutBuilder` cannot be there.)
///
/// With [stretch] the tiles are as high as the space they get (their content in the middle).
class QuickActions extends StatelessWidget {
  const QuickActions({
    super.key,
    this.onJoinEvent,
    this.onCreateRoom,
    this.onNewPlaylist,
    this.stretch = false,
    this.wide = false,
  });

  final VoidCallback? onJoinEvent;
  final VoidCallback? onCreateRoom;
  final VoidCallback? onNewPlaylist;

  /// `true`: the tiles are as high as the space (which must have a height: a row of equal
  /// parts); `false`: they are as high as their content.
  final bool stretch;

  /// `true`: the tiles lie down, with a line under their word. Only when the three tiles
  /// have [wideMinWidth] at least.
  final bool wide;

  /// The width from which the tiles lie down (three tiles of 280 and the gaps).
  static const double wideMinWidth = 3 * 280 + 2 * gap;

  /// The space between two tiles (8 on a wide page too: the three tiles are one group).
  static const double gap = 8;

  @override
  Widget build(BuildContext context) {
    final tiles = [
      _Tile(
        label: 'Join Event',
        caption: 'Find a live room',
        iconAsset: 'assets/icons/door_14.svg',
        iconHeight: 14,
        wide: wide,
        onPressed: onJoinEvent,
      ),
      _Tile(
        label: 'Create Room',
        caption: 'Start a voting session',
        iconAsset: 'assets/icons/circle_plus_15.svg',
        iconHeight: 16,
        wide: wide,
        primary: true,
        onPressed: onCreateRoom,
      ),
      _Tile(
        label: 'New Playlist',
        caption: 'Build one with friends',
        iconAsset: 'assets/icons/list_plus_14.svg',
        iconHeight: 12,
        wide: wide,
        onPressed: onNewPlaylist,
      ),
    ];
    return Row(
      crossAxisAlignment: stretch
          ? CrossAxisAlignment.stretch
          : CrossAxisAlignment.center,
      children: [
        for (var i = 0; i < tiles.length; i++) ...[
          if (i > 0) const SizedBox(width: gap),
          Expanded(child: tiles[i]),
        ],
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.label,
    required this.caption,
    required this.iconAsset,
    required this.iconHeight,
    required this.wide,
    this.primary = false,
    required this.onPressed,
  });

  final String label;

  /// The line that says what the button does (a wide tile only).
  final String caption;
  final String iconAsset;
  final double iconHeight;
  final bool wide;

  /// The main action (*Create Room*): the solid teal icon and the teal tint.
  final bool primary;

  final VoidCallback? onPressed;

  /// The rounded square of the icon.
  static const double _iconBox = 40;

  @override
  Widget build(BuildContext context) {
    final icon = _IconBox(
      asset: iconAsset,
      height: iconHeight,
      primary: primary,
      size: wide ? 44 : _iconBox,
    );
    final labelStyle = AppText.body12Medium.copyWith(
      height: 16 / 12,
      letterSpacing: 0.24,
      color: AppColors.textPrimary,
    );

    final Widget content;
    if (wide) {
      content = Row(
        children: [
          icon,
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body14SemiBold.copyWith(
                    height: 20 / 14,
                    letterSpacing: 0.14,
                  ),
                ),
                Text(
                  caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body12.copyWith(
                    height: 18 / 12,
                    letterSpacing: 0.12,
                    color: AppColors.textSoft,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    } else {
      content = Column(
        mainAxisSize: MainAxisSize.min,
        // In the middle of a tile that is higher than its content (see
        // QuickActions.stretch); with no free room, no change.
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          icon,
          const SizedBox(height: 8),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: labelStyle,
          ),
        ],
      );
    }

    return Semantics(
      button: true,
      label: label,
      onTap: onPressed,
      excludeSemantics: true,
      child: PressableSurface(
        onTap: onPressed,
        color: primary ? AppColors.surfaceTealTint : AppColors.surfaceChip,
        hoverColor: primary
            ? AppColors.actionPrimary.withValues(alpha: 0.16)
            : AppColors.surfaceCard,
        borderColor: primary
            ? AppColors.actionPrimary.withValues(alpha: 0.38)
            : AppColors.borderSubtle,
        hoverBorderColor: primary
            ? AppColors.actionPrimary.withValues(alpha: 0.6)
            : AppColors.actionPrimary.withValues(alpha: 0.3),
        padding: EdgeInsets.symmetric(
          // 4 at the sides of a phone tile: on a phone of 320 the three words (*New
          // Playlist*) still fit in a tile.
          horizontal: wide ? 16 : 4,
          vertical: wide ? 16 : 14,
        ),
        child: content,
      ),
    );
  }
}

/// The rounded square of the icon of a tile. The main action has a solid teal square (a dark
/// icon) with a soft glow; the others a raised dark square with a teal icon.
class _IconBox extends StatelessWidget {
  const _IconBox({
    required this.asset,
    required this.height,
    required this.primary,
    required this.size,
  });

  final String asset;
  final double height;
  final bool primary;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: primary ? AppColors.actionPrimary : AppColors.surfaceRaised,
          borderRadius: BorderRadius.circular(12),
          boxShadow: primary ? AppShadows.quickActionGlow : null,
        ),
        child: Center(
          child: SvgPicture.asset(
            asset,
            height: height,
            colorFilter: ColorFilter.mode(
              primary ? AppColors.textOnPrimary : AppColors.accentCyan,
              BlendMode.srcIn,
            ),
          ),
        ),
      ),
    );
  }
}
