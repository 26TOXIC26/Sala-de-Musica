import 'package:flutter/material.dart';

import '../../app/theme/app_layout.dart';
import '../../shared/widgets/responsive_layout.dart';

/// The cards of a list of devices, in as many columns as the space holds (bonus
/// VI.1).
///
/// A column is at least [minCardWidth] wide, and there are at most [maxColumns].
/// The cards are dealt one by one into the columns (the first card in the first
/// column, the second in the second...), and each column is its own stack of
/// cards, [runSpacing] apart. A card keeps its own height, and a tall card never
/// leaves a hole under its neighbours, which a grid of rows would do (a device
/// with friends is much higher than a device alone).
///
/// With one column (a narrow space) the cards are one under the other, exactly
/// like a `Column` of cards with gaps.
class DeviceColumns extends StatelessWidget {
  const DeviceColumns({
    super.key,
    required this.children,
    this.minCardWidth = 340,
    this.maxColumns = 3,
    this.spacing = AppLayout.columnGap,
    this.runSpacing = 16,
  }) : assert(maxColumns >= 1),
       assert(minCardWidth > 0);

  final List<Widget> children;

  /// The narrowest that a column may get.
  final double minCardWidth;

  /// The most columns, whatever the width.
  final int maxColumns;

  /// The space between two columns.
  final double spacing;

  /// The space between two cards of a column.
  final double runSpacing;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = ResponsiveGrid.columnsFor(
          constraints.maxWidth,
          minItemWidth: minCardWidth,
          maxColumns: maxColumns,
          spacing: spacing,
        );
        final columns = [
          for (var column = 0; column < count; column++)
            [for (var i = column; i < children.length; i += count) children[i]],
        ];
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var column = 0; column < count; column++) ...[
              if (column > 0) SizedBox(width: spacing),
              Expanded(
                // A column with no card keeps its width, so the cards of the
                // other columns do not grow.
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (index, card) in columns[column].indexed) ...[
                      if (index > 0) SizedBox(height: runSpacing),
                      card,
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
