import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import 'app_image.dart';
import 'premium_ring.dart';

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
///
/// **A Premium account** (bonus VI.3, [premium]) has a ring of the primary color around its picture
/// ([PremiumRing]), in every list of the app. The ring is **inside** [size]: the picture is that much
/// smaller, so a page that has a Premium person keeps the sizes of a page that has none.
class AppAvatar extends StatelessWidget {
  const AppAvatar({
    super.key,
    required this.size,
    this.image,
    this.premium = false,
  });

  /// The width and the height of the circle, in pixels.
  final double size;

  /// The picture, for example `NetworkImage(url)`. `null` means: no picture.
  final ImageProvider? image;

  /// `true` for an account on the Premium offer: the ring of the primary color around the picture.
  final bool premium;

  /// How thick the ring of a Premium account is for a picture of [size] pixels: thin on the tiny
  /// pictures (a host of 16 or 24), 2 pixels from 32 up (the picture at the top of a page is 34).
  static double premiumRingWidth(double size) {
    if (size < 20) return 1;
    if (size < 32) return 1.5;
    return 2;
  }

  @override
  Widget build(BuildContext context) {
    final ring = premium ? premiumRingWidth(size) : 0.0;
    final inner = size - 2 * ring;
    Widget picture;
    if (image == null) {
      picture = _NoPicture(size: inner);
    } else {
      picture = AppImage(
        image: image!,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _NoPicture(size: inner),
      );
    }

    if (!premium) {
      return SizedBox(
        width: size,
        height: size,
        child: ClipOval(child: picture),
      );
    }
    return SizedBox(
      width: size,
      height: size,
      child: PremiumRing(
        width: ring,
        glow: false,
        child: SizedBox(
          width: inner,
          height: inner,
          child: ClipOval(child: picture),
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
