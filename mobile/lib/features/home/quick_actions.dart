import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/pressable_surface.dart';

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

  final bool stretch;

  final bool wide;

  static const double wideMinWidth = 3 * 280 + 2 * gap;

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

  final String caption;
  final String iconAsset;
  final double iconHeight;
  final bool wide;

  final bool primary;

  final VoidCallback? onPressed;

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
          horizontal: wide ? 16 : 4,
          vertical: wide ? 16 : 14,
        ),
        child: content,
      ),
    );
  }
}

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
