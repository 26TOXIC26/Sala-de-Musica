import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// The frame of a card of the review page (Create Room, step 2): the text-field color,
/// corners of 12, a line of 1 in the raised color at 40 percent, and a shadow.
///
/// Figma: `1:305`, `1:345`, `1:393`. Figma draws the line **over** the card: the
/// content starts at the very edge (so a card of 420 has 420 of content, not 418). That
/// is why the line is painted in front of the child and takes no room.
class ReviewCard extends StatelessWidget {
  const ReviewCard({super.key, required this.child, required this.shadows});

  final Widget child;

  /// The shadow behind the card.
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
