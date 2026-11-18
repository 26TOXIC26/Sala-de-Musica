import 'package:flutter/material.dart';

import '../../app/theme/app_layout.dart';
import '../../shared/widgets/responsive_layout.dart';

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

  final double minCardWidth;

  final int maxColumns;

  final double spacing;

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
