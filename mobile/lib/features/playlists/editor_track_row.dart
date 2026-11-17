import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_image.dart';
import '../../shared/widgets/name_line.dart';
import '../events/event_cover_placeholder.dart';

/// One song in the list of the editor: a handle to drag, the cover, the title with its
/// length, the artist, who added it, and the three dots.
///
/// Figma: *Track 1* (`1:89`): the card color, corners of 12, 8 inside and 8 between the
/// parts, a very light shadow. **The handle** is a box of 32 x 48 with the grip of 8.3 x 13.3
/// in the middle. **The cover** is 48 (the raised color, corners of 8). **The words:** the
/// title (Inter Semi Bold 14, a line of 20, tracking 0.14) and 4 after it the length in a
/// small box (the page color, corners of 4, 6 at the sides; Inter 12, a line of 18, soft);
/// under them the artist (Inter 12, a line of 18, soft); and the line *Added by Sara 2m ago*
/// (Inter 12, a line of 18). A song that was added **a short while ago** has a green dot of 6
/// before the line, 2 of space above it, and the line is green; the others have the line in
/// the soft color, with no dot. **The three dots** are a round button of 40.
///
/// **Not drawn, because the backend has nothing for them:** the album after the artist, the
/// bar *Elena moved this up from #6*, *Julian listening now*, and the pending-sync badge.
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

  /// The length of the song, for example *4:18*. `null` draws no box for it.
  final String? lengthText;

  /// The line about who added the song, for example *Added by Sara 2m ago*. `null` draws no
  /// line.
  final String? addedText;

  /// The name in that line, what comes after it (` 2m ago`) and the id of the person: with
  /// the name and the id the line is *Added by* and the name as a link to their profile
  /// (mini phase 8.6), and [addedText] is only the words for the tests and the screen reader
  /// of a row without them. Leave the id out for the user's own songs (*You*).
  final String? addedName;
  final String addedAfter;
  final String? addedById;

  /// `true`: the line is green, with a dot (the song was added a short while ago).
  final bool isRecent;

  /// The cover. `null` shows the music note.
  final ImageProvider? cover;

  /// What the three dots do. `null` means that it does nothing yet.
  final VoidCallback? onMore;

  /// `false`: the three dots are not drawn (the user cannot change the songs of this
  /// playlist). Their room stays empty, so the words keep the same width.
  final bool showMore;

  /// The place of the row in a `SliverReorderableList`. When it is given, the handle starts
  /// the drag of the row (the cursor is a hand that grabs). `null`: the handle is only a
  /// picture.
  final int? dragIndex;

  /// `false`: no handle (the user cannot move the songs of this playlist), and the row
  /// starts 8 from the edge.
  final bool showGrip;

  /// Called when the track or its play button is tapped.
  final VoidCallback? onTap;

  /// Whether this song is currently playing.
  final bool isPlaying;

  /// Whether this song is the active song in the player.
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
              // A tap on the words plays the song too: the mouse shows a hand there. (The
              // keyboard plays it with the button on the cover.)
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
                              // Inter Semi Bold 14, a line of 20, tracking 0.14.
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

/// The handle on the left: a box of 32 x 48 with the grip of 8.3 x 13.3 in the middle. With a
/// [dragIndex] it starts the drag of its row.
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

/// The three dots: a round button of 40 with no color.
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
