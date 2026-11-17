import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import 'app_image.dart';

/// The logo of Sala de Musica (the headphones and the S, `assets/images/logo_mark.png`) in a
/// round-cornered tile with a thin line over its edge. The splash page, the Welcome page and
/// the side bar use it, so the screens that a user sees one after the other show the same
/// brand as the icon of the app and the start screen of the phone.
///
/// The picture is made by `tool/make_app_icons.swift` (it is the logo without its name, which
/// is written next to the tile). It is decoded at 3 times the size of the tile, not at its
/// 256 pixels: a small tile does not need more.
class LogoMark extends StatelessWidget {
  const LogoMark({super.key, required this.size, required this.radius});

  /// The width and the height of the tile.
  final double size;

  /// The corners of the tile.
  final double radius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: DecoratedBox(
        // The line is over the picture and takes no room: the tile is [size] x [size].
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: AppImage(
          image: ResizeImage(
            const AssetImage('assets/images/logo_mark.png'),
            width: (size * 3).round(),
          ),
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}
