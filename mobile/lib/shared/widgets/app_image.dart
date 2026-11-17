import 'package:flutter/material.dart';

import 'preserve_image_colors.dart';

/// A picture (a cover, a photo, an avatar) that keeps its true colors in light mode.
///
/// Light mode is the dark look of Figma seen through one color filter that covers the
/// whole app (see `AppTheme.lightColorFilterMatrix`). That filter would turn the colors
/// of a photo too, so every picture goes through this widget, which turns them back
/// ([PreserveImageColors]). **Never draw a picture with a bare `Image`** (a test,
/// `image_rules_test.dart`, reads the code and fails if a file does).
///
/// Only the picture is turned back, never what [errorBuilder] gives: the note of a
/// cover that cannot be loaded is a part of the page, so it follows the page into
/// light mode like the rest.
///
/// ```dart
/// AppImage(image: NetworkImage(url), fit: BoxFit.cover)
/// ```
class AppImage extends StatelessWidget {
  const AppImage({
    super.key,
    required this.image,
    this.width,
    this.height,
    this.fit,
    this.errorBuilder,
    this.excludeFromSemantics = false,
  });

  /// The picture: `NetworkImage(url)`, `AssetImage('assets/images/...')`...
  final ImageProvider image;

  final double? width;
  final double? height;

  /// How the picture fills its place (`BoxFit.cover` cuts it at the edges).
  final BoxFit? fit;

  /// What shows when the picture cannot be loaded (usually the note of a cover).
  final ImageErrorWidgetBuilder? errorBuilder;

  /// `true`: a screen reader skips the picture (a picture for the mood).
  final bool excludeFromSemantics;

  @override
  Widget build(BuildContext context) {
    return Image(
      image: image,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: errorBuilder,
      excludeFromSemantics: excludeFromSemantics,
      // `frameBuilder` wraps the picture only: when the picture fails, `errorBuilder`
      // answers instead and the frame builder is not used.
      frameBuilder: (context, picture, frame, wasSynchronouslyLoaded) =>
          PreserveImageColors(child: picture),
    );
  }
}
