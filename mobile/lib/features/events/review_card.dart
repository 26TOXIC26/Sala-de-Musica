import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

class ReviewCard extends StatelessWidget {
  const ReviewCard({super.key, required this.child, required this.shadows});

  final Widget child;

  final List<BoxShadow> shadows;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(12);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceTextField,
        borderRadius: radius,
        boxShadow: shadows,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: AppColors.surfaceRaised.withValues(alpha: 0.4),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}
