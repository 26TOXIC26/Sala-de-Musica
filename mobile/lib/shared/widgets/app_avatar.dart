import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';

/// A round picture of a person.
///
/// ```dart
/// AppAvatar(size: 32, image: AssetImage('assets/images/profile_sample.jpg'))
/// AppAvatar(size: 32) // no picture: a person on a dark disc
/// ```
///
/// The picture fills the circle (a wide picture is cut at the sides, like
/// Figma). A person who has no picture, or whose picture cannot be loaded, gets a
/// small person on a dark disc.
class AppAvatar extends StatelessWidget {
  const AppAvatar({super.key, required this.size, this.image});

  /// The width and the height of the circle, in pixels.
  final double size;

  /// The picture, for example `NetworkImage(url)`. `null` means: no picture.
  final ImageProvider? image;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: ClipOval(
        child: image == null
            ? _NoPicture(size: size)
            : Image(
                image: image!,
                fit: BoxFit.cover,
                // A picture that cannot be loaded (a wrong address, no network)
                // is the same as no picture.
                errorBuilder: (context, error, stackTrace) =>
                    _NoPicture(size: size),
              ),
      ),
    );
  }
}

/// What a person without a picture shows: the person of the top bar, on a dark
/// disc.
class _NoPicture extends StatelessWidget {
  const _NoPicture({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.surfaceRaised,
      child: Center(
        child: SvgPicture.asset(
          'assets/icons/user_round.svg',
          // The person takes about half of the circle.
          width: size / 2,
          height: size / 2,
          colorFilter: const ColorFilter.mode(
            AppColors.textSoft,
            BlendMode.srcIn,
          ),
        ),
      ),
    );
  }
}

/// The picture to give to an [AppAvatar] for the address [url] of a person (`avatar_url`
/// of the backend): a network picture, or `null` (the person on a dark disc) when there
/// is no address.
ImageProvider? avatarImage(String? url) {
  return url == null || url.isEmpty ? null : NetworkImage(url);
}
