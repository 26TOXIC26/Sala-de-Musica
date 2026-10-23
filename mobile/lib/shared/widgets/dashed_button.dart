import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

/// A wide pill with a dashed line, for an action that adds something (*+ Add
/// genre*).
///
/// Figma: the frame "Add genre" of the Edit profile page: 38 high, as wide as the
/// space it has, a line of 1 pixel inside the edge, dashes of 4 with 4 between
/// them, and the text in cyan (Inter Medium 12).
///
/// ```dart
/// DashedButton(label: '+ Add genre', onPressed: _addGenre)
/// ```
///
/// `onPressed: null` makes it pale (40%).
class DashedButton extends StatelessWidget {
  const DashedButton({super.key, required this.label, required this.onPressed});

  /// The text, for example `+ Add genre`.
  final String label;

  /// What happens on a tap. `null` means: the button is disabled.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onPressed == null ? 0.4 : 1,
      child: CustomPaint(
        foregroundPainter: const DashedPillPainter(color: AppColors.textSoft),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onPressed,
            customBorder: const StadiumBorder(),
            child: SizedBox(
              height: 38,
              child: Center(
                child: Text(
                  label,
                  // Figma: Body/12/Medium with an "Auto" line (15 for a text of
                  // 12), in cyan.
                  style: AppText.body12Medium.copyWith(
                    height: 15 / 12,
                    color: AppColors.accentCyan,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Draws the dashed line of a fully round pill, inside the edge of its box.
class DashedPillPainter extends CustomPainter {
  const DashedPillPainter({
    required this.color,
    this.strokeWidth = 1,
    this.dash = 4,
    this.gap = 4,
  }) : assert(dash > 0),
       assert(gap >= 0);

  final Color color;

  /// The thickness of the line.
  final double strokeWidth;

  /// The length of a dash, and of the empty space after it.
  final double dash;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    // Inside the edge: the middle of the line is half a line from the edge.
    final box = (Offset.zero & size).deflate(strokeWidth / 2);
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(box, Radius.circular(box.shortestSide / 2)),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    for (final metric in path.computeMetrics()) {
      for (final (start, end) in dashesOn(
        metric.length,
        dash: dash,
        gap: gap,
      )) {
        canvas.drawPath(metric.extractPath(start, end), paint);
      }
    }
  }

  /// Where the dashes are on a line of [length]: for each one, the place where it
  /// starts and the place where it ends.
  ///
  /// The pattern is stretched or squeezed a little (by less than a pixel for a
  /// dash) so that a whole number of dashes fits. So where the two ends of the
  /// line meet there is a hole like all the others, and not a dash that is twice
  /// as long.
  static List<(double, double)> dashesOn(
    double length, {
    required double dash,
    required double gap,
  }) {
    final period = dash + gap;
    final count = math.max(1, (length / period).round());
    final scale = length / (count * period);
    return [
      for (var i = 0; i < count; i++)
        (i * period * scale, (i * period + dash) * scale),
    ];
  }

  @override
  bool shouldRepaint(DashedPillPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.dash != dash ||
        oldDelegate.gap != gap;
  }
}
