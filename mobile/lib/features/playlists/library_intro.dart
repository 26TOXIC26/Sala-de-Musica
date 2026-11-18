import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import 'new_playlist_button.dart';

class LibraryIntro extends StatelessWidget {
  const LibraryIntro({
    super.key,
    required this.title,
    required this.subtitle,
    this.onNewPlaylist,
  });

  final String title;

  final String subtitle;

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
