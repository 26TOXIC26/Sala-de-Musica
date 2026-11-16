import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../shared/widgets/responsive_layout.dart';

/// Cards in columns (Figma `1:2195`: two columns, 8 apart). Each row has [columns] slots of
/// the same width; a short last row leaves its last slots empty, so the cards keep the width
/// of the others. **A card is as high as its content**: two cards in a row can have two
/// heights (the row is as high as the higher one).
///
/// A phone has the 2 columns of Figma, 8 apart (the defaults). A wider page (bonus VI.1)
/// gives the number of columns that its width holds ([columnsFor]) and [wideSpacing]: each
/// card stays about as wide as on a phone (180 to 240 pixels), so its cover stays a small
/// sharp square instead of a blown-up picture. There the cards of a row can also be
/// [equalHeight]: with 5 or 6 cards side by side, one title of two lines would otherwise
/// leave a ragged bottom edge.
class PlaylistGrid extends StatelessWidget {
  const PlaylistGrid({
    super.key,
    required this.children,
    this.columns = phoneColumns,
    this.spacing = phoneSpacing,
    this.equalHeight = false,
  }) : assert(columns >= 1);

  final List<Widget> children;

  /// How many cards stand side by side.
  final int columns;

  /// The space between two cards, side by side and one under the other.
  final double spacing;

  /// `true`: the cards of a row are all as high as the highest one of the row (their
  /// colors end on one line). `false`: each card is as high as its content (Figma).
  final bool equalHeight;

  /// The columns of a phone (Figma).
  static const int phoneColumns = 2;

  /// The space between the cards on a phone (Figma).
  static const double phoneSpacing = 8;

  /// The narrowest that a card gets on a wide page.
  static const double minCardWidth = 180;

  /// The most columns, whatever the width.
  static const int maxColumns = 6;

  /// The space between the cards on a wide page.
  static const double wideSpacing = 16;

  /// How many columns a wide page holds in [width] pixels: as many cards of at least
  /// [minCardWidth] as fit, [wideSpacing] apart, and never fewer than the 2 of a phone.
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

  /// The row of the cards that start at [start].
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
    // A row that stretches its cards needs a height to stretch to: the highest card.
    return equalHeight ? IntrinsicHeight(child: row) : row;
  }
}
