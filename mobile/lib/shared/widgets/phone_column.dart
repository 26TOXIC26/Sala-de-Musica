import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// Shows [child] inside a phone-sized column when the window is wide.
///
/// Why? The Figma design is 390 px wide (a phone). When we run the app in
/// Chrome on a big screen, a page would stretch over the whole window.
/// With this widget the page keeps the phone width, so we can compare it
/// with Figma.
///
/// On a real phone (a narrow screen) it does nothing: the page fills the screen.
class PhoneColumn extends StatelessWidget {
  const PhoneColumn({super.key, required this.child});

  /// The widget to show (for us: all the pages of the app).
  final Widget child;

  /// The width of the phone frames in Figma.
  static const double phoneWidth = 390;

  /// A window up to this width is a phone. A wider window is a computer.
  static const double phoneMaxWidth = 600;

  @override
  Widget build(BuildContext context) {
    // `LayoutBuilder` tells us how much space we have.
    return LayoutBuilder(
      builder: (context, constraints) {
        // A phone: use the whole width.
        if (constraints.maxWidth <= phoneMaxWidth) return child;

        // A computer: black sides and a phone-sized column in the middle.
        return ColoredBox(
          color: AppColors.computerSides,
          child: Center(
            child: SizedBox(width: phoneWidth, child: child),
          ),
        );
      },
    );
  }
}
