import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import 'app_image.dart';

class TrackArtwork extends StatelessWidget {
  const TrackArtwork({super.key, this.url, this.size = 48, this.radius = 8});

  final String? url;

  final double size;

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
            : AppImage(
                image: NetworkImage(address),
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    _NoPicture(size: size),
              ),
      ),
    );
  }
}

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
