import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_image.dart';
import '../../shared/widgets/name_line.dart';
import '../events/event_cover_placeholder.dart';

class EditorTrackRow extends StatelessWidget {
  const EditorTrackRow({
    super.key,
    required this.title,
    required this.artist,
    this.lengthText,
    this.addedText,
    this.addedName,
    this.addedAfter = '',
    this.addedById,
    this.isRecent = false,
    this.cover,
    this.onMore,
    this.showMore = true,
    this.dragIndex,
    this.showGrip = true,
    this.onTap,
    this.isPlaying = false,
    this.isCurrent = false,
  });

  final String title;
  final String artist;

  final String? lengthText;

  final String? addedText;

  final String? addedName;
  final String addedAfter;
  final String? addedById;

  final bool isRecent;

  final ImageProvider? cover;

  final VoidCallback? onMore;

  final bool showMore;

  final int? dragIndex;

  final bool showGrip;

  final VoidCallback? onTap;

  final bool isPlaying;

  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final line = addedText;
    final length = lengthText;
    final soft = AppText.body12.copyWith(
      color: AppColors.textSoft,
      letterSpacing: 0.12,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppShadows.subtle,
      ),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Row(
          children: [
            if (showGrip) ...[
              _Grip(dragIndex: dragIndex),
              const SizedBox(width: 8),
            ],
            _Cover(
              cover,
              onPlay: onTap,
              isPlaying: isPlaying,
              isCurrent: isCurrent,
              title: title,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: MouseRegion(
                cursor: onTap == null
                    ? MouseCursor.defer
                    : SystemMouseCursors.click,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onTap,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.body14SemiBold.copyWith(
                                color: isCurrent
                                    ? AppColors.accentCyan
                                    : AppColors.textPrimary,
                                height: 20 / 14,
                                letterSpacing: 0.14,
                              ),
                            ),
                          ),
                          if (length != null) ...[
                            const SizedBox(width: 4),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: AppColors.backgroundPage,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                                child: Text(length, maxLines: 1, style: soft),
                              ),
                            ),
                          ],
                        ],
                      ),
                      Text(
                        artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: soft,
                      ),
                      if (line != null)
                        Padding(
                          padding: EdgeInsets.only(top: isRecent ? 2 : 0),
                          child: Row(
                            children: [
                              if (isRecent) ...[
                                const SizedBox(
                                  width: 6,
                                  height: 6,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: AppColors.statusSuccess,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                              ],
                              Flexible(
                                child: addedName != null
                                    ? NameLine(
                                        before: 'Added by ',
                                        name: addedName!,
                                        after: addedAfter,
                                        userId: addedById,
                                        style: isRecent
                                            ? soft.copyWith(
                                                color: AppColors.statusSuccess,
                                              )
                                            : soft,
                                      )
                                    : Text(
                                        line,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: isRecent
                                            ? soft.copyWith(
                                                color: AppColors.statusSuccess,
                                              )
                                            : soft,
                                      ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            if (showMore)
              _MoreButton(title: title, onPressed: onMore)
            else
              const SizedBox(width: 40),
          ],
        ),
      ),
    );
  }
}

class _Grip extends StatelessWidget {
  const _Grip({this.dragIndex});

  final int? dragIndex;

  @override
  Widget build(BuildContext context) {
    final grip = SizedBox(
      width: 32,
      height: 48,
      child: Center(
        child: ExcludeSemantics(
          child: SvgPicture.asset(
            'assets/icons/grip_13.svg',
            width: 8.33333,
            height: 13.3333,
            colorFilter: const ColorFilter.mode(
              AppColors.textSoft,
              BlendMode.srcIn,
            ),
          ),
        ),
      ),
    );
    final index = dragIndex;
    if (index == null) return grip;
    return MouseRegion(
      cursor: SystemMouseCursors.grab,
      child: ReorderableDragStartListener(index: index, child: grip),
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover(
    this.image, {
    this.onPlay,
    this.isPlaying = false,
    this.isCurrent = false,
    this.title,
  });

  final ImageProvider? image;
  final VoidCallback? onPlay;
  final bool isPlaying;
  final bool isCurrent;
  final String? title;

  @override
  Widget build(BuildContext context) {
    const note = EventCoverPlaceholder(noteHeight: 18);
    final content = ColoredBox(
      color: AppColors.surfaceRaised,
      child: image == null
          ? note
          : AppImage(
              image: image!,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => note,
            ),
    );

    return SizedBox(
      width: 48,
      height: 48,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: onPlay == null
            ? content
            : Stack(
                fit: StackFit.expand,
                children: [
                  content,
                  Center(
                    child: Semantics(
                      button: true,
                      label: isPlaying
                          ? 'Pause ${title ?? "song"}'
                          : 'Play ${title ?? "song"}',
                      child: Material(
                        type: MaterialType.transparency,
                        child: InkWell(
                          onTap: onPlay,
                          customBorder: const CircleBorder(),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: isPlaying
                                  ? AppColors.actionPrimary
                                  : (isCurrent
                                        ? AppColors.actionPrimary.withValues(
                                            alpha: 0.85,
                                          )
                                        : AppColors.backgroundPage.withValues(
                                            alpha: 0.65,
                                          )),
                              shape: BoxShape.circle,
                            ),
                            child: SizedBox(
                              width: 24,
                              height: 24,
                              child: Center(
                                child: SvgPicture.asset(
                                  isPlaying
                                      ? 'assets/icons/pause_20.svg'
                                      : 'assets/icons/play_20.svg',
                                  width: 10,
                                  height: 10,
                                  colorFilter: ColorFilter.mode(
                                    isPlaying || isCurrent
                                        ? AppColors.textOnPrimary
                                        : AppColors.textPrimary,
                                    BlendMode.srcIn,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _MoreButton extends StatelessWidget {
  const _MoreButton({required this.title, required this.onPressed});

  final String title;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      enabled: true,
      label: 'More options for $title',
      onTap: onPressed,
      child: ExcludeSemantics(
        child: Material(
          type: MaterialType.transparency,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onPressed,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: 40,
              height: 40,
              child: Center(
                child: SvgPicture.asset(
                  'assets/icons/more_vertical_13.svg',
                  width: 3.33333,
                  height: 13.3333,
                  colorFilter: const ColorFilter.mode(
                    AppColors.textSoft,
                    BlendMode.srcIn,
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
