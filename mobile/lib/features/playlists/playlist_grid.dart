import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../shared/widgets/responsive_layout.dart';

class PlaylistGrid extends StatelessWidget {
  const PlaylistGrid({
    super.key,
    required this.children,
    this.columns = phoneColumns,
    this.spacing = phoneSpacing,
    this.equalHeight = false,
  }) : assert(columns >= 1);

  final List<Widget> children;

  final int columns;

  final double spacing;

  final bool equalHeight;

  static const int phoneColumns = 2;

  static const double phoneSpacing = 8;

  static const double minCardWidth = 180;

  static const int maxColumns = 6;

  static const double wideSpacing = 16;

  static int columnsFor(double width) {
    final fit = ResponsiveGrid.columnsFor(
      width,
      minItemWidth: minCardWidth,
      maxColumns: maxColumns,
      spacing: wideSpacing,
    );
    return math.max(2, fit);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var start = 0; start < children.length; start += columns) ...[
          if (start > 0) SizedBox(height: spacing),
          _row(start),
        ],
      ],
    );
  }

  Widget _row(int start) {
    final row = Row(
      crossAxisAlignment: equalHeight
          ? CrossAxisAlignment.stretch
          : CrossAxisAlignment.start,
      children: [
        for (var column = 0; column < columns; column++) ...[
          if (column > 0) SizedBox(width: spacing),
          Expanded(
            child: start + column < children.length
                ? children[start + column]
                : const SizedBox.shrink(),
          ),
        ],
      ],
    );
    return equalHeight ? IntrinsicHeight(child: row) : row;
  }
}
