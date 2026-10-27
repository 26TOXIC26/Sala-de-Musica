import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import 'new_playlist_button.dart';

/// The title block of the Library: *Crate Library*, a line of numbers under it, and the
/// button *New Playlist* on the right.
///
/// Figma: `1:2097`, 350 x 42. The title is Plus Jakarta Sans SemiBold 18 (a line of 24,
/// tracking -0.09), the line under it Inter Regular 12 (a line of 18, tracking 0.12) in
/// the soft color. The button is 36 high, in the middle of the 42.
class LibraryIntro extends StatelessWidget {
  const LibraryIntro({
    super.key,
    required this.title,
    required this.subtitle,
    this.onNewPlaylist,
  });

  final String title;

  /// The line under the title (for example *14 curated lists · 4 collaborative*).
  final String subtitle;

  /// What the button does.
  final VoidCallback? onNewPlaylist;

  @override
  Widget build(BuildContext context) {
    final line = AppText.body12.copyWith(
      color: AppColors.textSoft,
      letterSpacing: 0.12,
    );
    return Row(
      children: [
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.title18.copyWith(
                  height: 24 / 18,
                  letterSpacing: -0.09,
                ),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                // The line is 18 high even when it has no words (while the playlists
                // load), so the page does not move when the words come.
                strutStyle: StrutStyle.fromTextStyle(
                  line,
                  forceStrutHeight: true,
                ),
                style: line,
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        NewPlaylistButton(onPressed: onNewPlaylist),
      ],
    );
  }
}
