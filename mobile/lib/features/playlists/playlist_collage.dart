import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../shared/widgets/app_image.dart';
import '../events/event_cover_placeholder.dart';

/// The picture of a playlist: the covers of its first 4 songs in a square of 2 by 2.
///
/// Figma: the *Collage Artwork Slot* (`1:2136`), 80 x 80: the card color, corners of 8 and
/// a very light shadow, 2 inside and 2 between the 4 tiles (37 each, corners of 2). The
/// page color lies over the pictures at 10 percent (it makes them a little darker). A
/// tile with no cover (a playlist with fewer than 4 songs, or a song with no cover) shows
/// the music note on a dark tile.
class PlaylistCollage extends StatelessWidget {
  const PlaylistCollage({super.key, required this.covers, this.size = 80});

  /// The covers, in order (the first 4 are drawn). A `null` is a tile with no cover.
  final List<ImageProvider?> covers;

  /// The width and the height of the square.
  final double size;

  ImageProvider? _cover(int index) =>
      index < covers.length ? covers[index] : null;

  @override
  Widget build(BuildContext context) {
    final outer = BorderRadius.circular(8);
    return SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: outer,
          boxShadow: AppShadows.subtle,
        ),
        child: ClipRRect(
          borderRadius: outer,
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.all(2),
                child: Column(
                  children: [
                    for (var row = 0; row < 2; row++) ...[
                      if (row > 0) const SizedBox(height: 2),
                      Expanded(
                        child: Row(
                          // The tiles fill the height of the row: without this a tile
                          // is as high as its picture (nothing at all while it loads).
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var column = 0; column < 2; column++) ...[
                              if (column > 0) const SizedBox(width: 2),
                              Expanded(child: _Tile(_cover(row * 2 + column))),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Positioned.fill(
                child: ColoredBox(
                  color: AppColors.backgroundPage.withValues(alpha: 0.10),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile(this.cover);

  final ImageProvider? cover;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: cover == null
          ? const EventCoverPlaceholder(noteHeight: 15)
          : AppImage(
              image: cover!,
              fit: BoxFit.cover,
              // A cover that cannot be loaded is the same as no cover.
              errorBuilder: (context, error, stackTrace) =>
                  const EventCoverPlaceholder(noteHeight: 15),
            ),
    );
  }
}
