import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../shared/widgets/app_image.dart';
import '../events/event_cover_placeholder.dart';

class PlaylistCollage extends StatelessWidget {
  const PlaylistCollage({super.key, required this.covers, this.size = 80});

  final List<ImageProvider?> covers;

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
              errorBuilder: (context, error, stackTrace) =>
                  const EventCoverPlaceholder(noteHeight: 15),
            ),
    );
  }
}
