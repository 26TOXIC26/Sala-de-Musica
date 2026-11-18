import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../app/theme/app_layout.dart';

class ResponsiveBuilder extends StatelessWidget {
  const ResponsiveBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, WindowSize size) builder;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.hasBoundedWidth
            ? WindowSize.forWidth(constraints.maxWidth)
            : WindowSize.compact;
        return builder(context, size);
      },
    );
  }
}

class ContentWidth extends StatelessWidget {
  const ContentWidth({
    super.key,
    this.maxWidth = AppLayout.readingMaxWidth,
    required this.child,
  });

  final double maxWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth
            ? math.min(maxWidth, constraints.maxWidth)
            : maxWidth;
        return Align(
          alignment: Alignment.topCenter,
          heightFactor: 1,
          child: SizedBox(width: width, child: child),
        );
      },
    );
  }
}

class ResponsiveGrid extends StatelessWidget {
  const ResponsiveGrid({
    super.key,
    required this.children,
    this.minItemWidth = 320,
    this.maxColumns = 3,
    this.spacing = AppLayout.columnGap,
    this.runSpacing = 16,
    this.equalHeight = false,
  }) : assert(maxColumns >= 1),
       assert(minItemWidth > 0);

  final List<Widget> children;

  final double minItemWidth;

  final int maxColumns;

  final double spacing;

  final double runSpacing;

  final bool equalHeight;

  static int columnsFor(
    double width, {
    required double minItemWidth,
    required int maxColumns,
    double spacing = AppLayout.columnGap,
  }) {
    if (!width.isFinite) return 1;
    final fit = ((width + spacing) / (minItemWidth + spacing)).floor();
    return math.max(1, math.min(maxColumns, fit));
  }

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = columnsFor(
          constraints.maxWidth,
          minItemWidth: minItemWidth,
          maxColumns: maxColumns,
          spacing: spacing,
        );
        if (columns == 1) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) SizedBox(height: runSpacing),
                children[i],
              ],
            ],
          );
        }
        final rows = <Widget>[];
        for (var start = 0; start < children.length; start += columns) {
          if (start > 0) rows.add(SizedBox(height: runSpacing));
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
          rows.add(equalHeight ? IntrinsicHeight(child: row) : row);
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: rows,
        );
      },
    );
  }
}

class TwoPane extends StatelessWidget {
  const TwoPane({
    super.key,
    required this.start,
    required this.end,
    this.breakpoint = AppLayout.expandedWidth,
    this.startFlex = 1,
    this.endFlex = 1,
    this.startWidth,
    this.gap = AppLayout.columnGap,
    this.stackedGap = 16,
  });

  final Widget start;
  final Widget end;

  final double? startWidth;

  final double breakpoint;

  final int startFlex;
  final int endFlex;

  final double gap;

  final double stackedGap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < breakpoint) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              start,
              SizedBox(height: stackedGap),
              end,
            ],
          );
        }
        final fixed = startWidth;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (fixed != null)
              SizedBox(width: fixed, child: start)
            else
              Expanded(flex: startFlex, child: start),
            SizedBox(width: gap),
            Expanded(flex: endFlex, child: end),
          ],
        );
      },
    );
  }
}
