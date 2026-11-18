import 'package:flutter/material.dart';

import 'preserve_image_colors.dart';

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

  final ImageProvider image;

  final double? width;
  final double? height;

  final BoxFit? fit;

  final ImageErrorWidgetBuilder? errorBuilder;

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
      frameBuilder: (context, picture, frame, wasSynchronouslyLoaded) =>
          PreserveImageColors(child: picture),
    );
  }
}
