import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import 'app_image.dart';

class LogoMark extends StatelessWidget {
  const LogoMark({super.key, required this.size, required this.radius});

  final double size;

  final double radius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: DecoratedBox(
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
