import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_image.dart';
import '../events/event_cover_placeholder.dart';
import 'playlist_badge.dart';

class PlaylistGridCard extends StatelessWidget {
  const PlaylistGridCard({
    super.key,
    required this.title,
    this.subtitle,
    required this.metricsText,
    required this.isPublic,
    this.cover,
    this.onTap,
    this.onPlay,
  });

  final String title;

  final String? subtitle;

  final String metricsText;

  final bool isPublic;

  final ImageProvider? cover;

  final VoidCallback? onTap;
  final VoidCallback? onPlay;

  @override
  Widget build(BuildContext context) {
    final line = subtitle;
    final content = Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: _Cover(
              title: title,
              isPublic: isPublic,
              cover: cover,
              onPlay: onPlay,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppText.body14SemiBold.copyWith(
              height: 20 / 14,
              letterSpacing: 0.14,
            ),
          ),
          if (line != null && line.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                line,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body12.copyWith(
                  color: AppColors.textSoft,
                  letterSpacing: 0.12,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              metricsText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.body14SemiBold.copyWith(
                color: AppColors.textSoft,
                height: 16 / 14,
                letterSpacing: 0.28,
              ),
            ),
          ),
        ],
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceChip,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: AppShadows.subtle,
      ),
      child: onTap == null
          ? content
          : Semantics(
              button: true,
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(12),
                  child: content,
                ),
              ),
            ),
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({
    required this.title,
    required this.isPublic,
    required this.cover,
    required this.onPlay,
  });

  final String title;
  final bool isPublic;
  final ImageProvider? cover;
  final VoidCallback? onPlay;

  @override
  Widget build(BuildContext context) {
    const note = EventCoverPlaceholder(noteHeight: 40);
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: ColoredBox(
        color: AppColors.surfaceRaised,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (cover == null)
              note
            else
              AppImage(
                image: cover!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => note,
              ),
            Positioned(
              left: 8,
              top: 8,
              child: PlaylistBadge(isPublic: isPublic),
            ),
            Positioned(
              right: 8,
              bottom: 8,
              child: _PlayButton(title: title, onPressed: onPlay),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.title, required this.onPressed});

  final String title;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      enabled: true,
      label: 'Play $title',
      onTap: onPressed,
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: AppShadows.floating,
          ),
          child: Material(
            color: AppColors.actionPrimary,
            shape: const CircleBorder(),
            child: InkWell(
              onTap: onPressed ?? () {},
              customBorder: const CircleBorder(),
              child: SizedBox(
                width: 32,
                height: 32,
                child: Center(
                  child: SvgPicture.asset(
                    'assets/icons/play_9.svg',
                    width: 7.33333,
                    height: 9.33333,
                    colorFilter: const ColorFilter.mode(
                      AppColors.textOnPrimary,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
