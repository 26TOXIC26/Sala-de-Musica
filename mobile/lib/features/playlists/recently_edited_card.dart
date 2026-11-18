import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import 'playlist_collage.dart';

class RecentlyEditedCard extends StatelessWidget {
  const RecentlyEditedCard({
    super.key,
    required this.covers,
    required this.title,
    this.isOpen = false,
    required this.subtitle,
    required this.tracksText,
    this.durationText,
    this.editedText,
    this.onEdit,
    this.onPlay,
    this.collageSize = phoneCollageSize,
  });

  final List<ImageProvider?> covers;

  static const double phoneCollageSize = 80;

  final double collageSize;

  final String title;

  final bool isOpen;

  final String subtitle;

  final String tracksText;
  final String? durationText;

  final String? editedText;

  final VoidCallback? onEdit;
  final VoidCallback? onPlay;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceChip,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: AppShadows.floating,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PlaylistCollage(covers: covers, size: collageSize),
                const SizedBox(width: 16),
                Expanded(child: _Metadata(card: this)),
              ],
            ),
            if (editedText != null) ...[
              const SizedBox(height: 16),
              _EditedBar(text: editedText!),
            ],
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                children: [
                  Expanded(
                    child: _CardButton(
                      label: 'Edit Tracks',
                      iconAsset: 'assets/icons/list_edit_14.svg',
                      iconSize: const Size(13.5, 12),
                      iconColor: AppColors.actionPrimary,
                      color: AppColors.surfaceCard,
                      textColor: AppColors.textPrimary,
                      onPressed: onEdit,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _CardButton(
                      label: 'Play Crate',
                      iconAsset: 'assets/icons/play_11.svg',
                      iconSize: const Size(8.25, 10.5),
                      iconColor: AppColors.textOnPrimary,
                      color: AppColors.actionPrimary,
                      textColor: AppColors.textOnPrimary,
                      shadows: AppShadows.createButtonGlow,
                      onPressed: onPlay,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Metadata extends StatelessWidget {
  const _Metadata({required this.card});

  final RecentlyEditedCard card;

  @override
  Widget build(BuildContext context) {
    final duration = card.durationText;
    final numbers = AppText.body14SemiBold.copyWith(
      height: 16 / 14,
      letterSpacing: 0.28,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                card.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.title18.copyWith(
                  height: 24 / 18,
                  letterSpacing: -0.09,
                ),
              ),
            ),
            if (card.isOpen) ...[
              const SizedBox(width: 8),
              SvgPicture.asset(
                'assets/icons/lock_open_14.svg',
                width: 10.6667,
                height: 14,
                colorFilter: const ColorFilter.mode(
                  AppColors.textSoft,
                  BlendMode.srcIn,
                ),
              ),
            ],
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
            card.subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.body12.copyWith(
              color: AppColors.textSoft,
              letterSpacing: 0.12,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            children: [
              Text(
                card.tracksText,
                maxLines: 1,
                style: numbers.copyWith(color: AppColors.textSoft),
              ),
              if (duration != null) ...[
                const SizedBox(width: 4),
                Text('·', style: numbers.copyWith(color: AppColors.textMuted)),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    duration,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: numbers.copyWith(color: AppColors.textSoft),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _EditedBar extends StatelessWidget {
  const _EditedBar({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfaceTextField,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
          child: Align(
            alignment: Alignment.centerRight,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SvgPicture.asset(
                  'assets/icons/cloud_check_13.svg',
                  width: 12.8333,
                  height: 9.3333,
                  colorFilter: const ColorFilter.mode(
                    AppColors.statusSuccess,
                    BlendMode.srcIn,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  text,
                  maxLines: 1,
                  style: AppText.body12Medium.copyWith(
                    color: AppColors.statusSuccess,
                    height: 16 / 12,
                    letterSpacing: 0.24,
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

class _CardButton extends StatelessWidget {
  const _CardButton({
    required this.label,
    required this.iconAsset,
    required this.iconSize,
    required this.iconColor,
    required this.color,
    required this.textColor,
    required this.onPressed,
    this.shadows,
  });

  final String label;
  final String iconAsset;
  final Size iconSize;
  final Color iconColor;
  final Color color;
  final Color textColor;
  final VoidCallback? onPressed;
  final List<BoxShadow>? shadows;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(8);
    return Semantics(
      container: true,
      button: true,
      enabled: true,
      label: label,
      onTap: onPressed,
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            boxShadow: shadows,
          ),
          child: Material(
            color: color,
            borderRadius: borderRadius,
            child: InkWell(
              onTap: onPressed,
              borderRadius: borderRadius,
              child: SizedBox(
                height: 44,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SvgPicture.asset(
                      iconAsset,
                      width: iconSize.width,
                      height: iconSize.height,
                      colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      label,
                      maxLines: 1,
                      style: AppText.body14SemiBold.copyWith(
                        color: textColor,
                        height: 20 / 14,
                        letterSpacing: 0.14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
