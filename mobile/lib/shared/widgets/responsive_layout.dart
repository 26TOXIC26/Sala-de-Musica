import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../app/theme/app_layout.dart';

/// Builds its child from the size of the space that it has (not of the window):
/// inside the tabs that space is the window minus the side bar.
///
/// ```dart
/// ResponsiveBuilder(
///   builder: (context, size) => size.isCompact ? phoneLayout : wideLayout,
/// )
/// ```
class ResponsiveBuilder extends StatelessWidget {
  const ResponsiveBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, WindowSize size) builder;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // A space with no limit (inside a row that scrolls sideways) gets the phone
        // layout: there a wide layout would only grow without end.
        final size = constraints.hasBoundedWidth
            ? WindowSize.forWidth(constraints.maxWidth)
            : WindowSize.compact;
        return builder(context, size);
      },
    );
  }
}

/// Makes [child] exactly as wide as the space, but never wider than [maxWidth],
/// in the middle of the space (at the top).
///
/// On a phone the space is narrower than [maxWidth], so the child gets the whole
/// width, as before: this widget only matters on a wide window, where it keeps
/// the texts and the fields of a page from stretching over the whole screen.
/// (The width is exact, not "at most": a `Column` that leans its texts on the
/// left keeps its whole width and does not shrink to its widest line.)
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

/// The cards of a list, in as many columns as the space holds.
///
/// A column is at least [minItemWidth] wide, and there are at most [maxColumns].
/// With one column (a phone) the cards are one under the other, [runSpacing]
/// apart, exactly like a `Column` of cards with gaps: the Figma layout does not
/// change. With more columns the cards of a row share the width, [spacing] apart;
/// a row is as high as its highest card, and with [equalHeight] every card of the
/// row is stretched to that height (so the edges of the cards line up).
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

  /// The narrowest that a column may get.
  final double minItemWidth;

  /// The most columns, whatever the width.
  final int maxColumns;

  /// The space between two columns.
  final double spacing;

  /// The space between two rows (and between two cards on a phone).
  final double runSpacing;

  /// `true`: the cards of a row are all as high as the highest one.
  final bool equalHeight;

  /// How many columns a space [width] pixels wide holds.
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
                  // The last row may be short: empty places keep the widths.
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

/// Two parts of a page: one under the other on a narrow space (the Figma layout),
/// side by side when the space is at least [breakpoint] wide.
///
/// Side by side, [start] is on the left and takes [startFlex] shares of the width,
/// [end] takes [endFlex] shares, and [gap] is between them; both start at the top.
/// With [startWidth] the start is exactly that wide instead (a column of fixed
/// width, like the card of a person), and the end takes the rest.
/// One under the other, [start] comes first and [stackedGap] is between them.
///
/// [breakpoint] is compared with the space of this widget, not with the window:
/// inside a page that has side padding and a maximum width, give the width of the
/// content at which the two parts fit side by side.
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

  /// The width of [start] side by side, or `null`: [startFlex] shares.
  final double? startWidth;

  /// The narrowest space that shows the two parts side by side.
  final double breakpoint;

  final int startFlex;
  final int endFlex;

  /// The space between the two parts side by side.
  final double gap;

  /// The space between the two parts one under the other.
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
