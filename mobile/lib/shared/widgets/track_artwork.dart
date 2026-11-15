import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import 'preserve_image_colors.dart';

/// The cover of a song: a square picture with round corners. A song with no cover,
/// or a cover that cannot be loaded, shows a music note on a dark square.
///
/// Figma: the Album artwork of the List row: 48 x 48, corners of 8.
///
/// ```dart
/// TrackArtwork(url: track.artworkUrl)
/// ```
class TrackArtwork extends StatelessWidget {
  const TrackArtwork({super.key, this.url, this.size = 48, this.radius = 8});

  /// The address of the picture. `null` or empty means: no picture.
  final String? url;

  /// The width and the height, in pixels.
  final double size;

  /// The round corners, in pixels.
  final double radius;

  @override
  Widget build(BuildContext context) {
    final address = url;
    return SizedBox(
      width: size,
      height: size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: address == null || address.isEmpty
            ? _NoPicture(size: size)
            : PreserveImageColors(
                child: Image.network(
                  address,
                  fit: BoxFit.cover,
                  // A cover that cannot be loaded is the same as no cover.
                  errorBuilder: (context, error, stackTrace) =>
                      _NoPicture(size: size),
                ),
              ),
      ),
    );
  }
}

/// What a song without a cover shows: a music note on a dark square.
class _NoPicture extends StatelessWidget {
  const _NoPicture({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.surfaceRaised,
      child: Center(
        child: SvgPicture.asset(
          'assets/icons/music_note.svg',
          // The note takes about a third of the square (the file is 10 x 15).
          height: size / 3,
          colorFilter: const ColorFilter.mode(
            AppColors.textSoft,
            BlendMode.srcIn,
          ),
        ),
      ),
    );
  }
}
