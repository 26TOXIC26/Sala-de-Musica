import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

class DashedButton extends StatelessWidget {
  const DashedButton({super.key, required this.label, required this.onPressed});

  final String label;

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

class DashedPillPainter extends CustomPainter {
  const DashedPillPainter({
    required this.color,
    this.strokeWidth = 1,
    this.dash = 4,
    this.gap = 4,
  }) : assert(dash > 0),
       assert(gap >= 0);

  final Color color;

  final double strokeWidth;

  final double dash;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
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
