import 'package:flutter/material.dart';

/// Cards in two columns, 8 apart (Figma `1:2195`). Each row has two slots of the same
/// width; a row with one card leaves its second slot empty, so the card keeps the width
/// of the others. **A card is as high as its content**: two cards in a row can have two
/// heights (the row is as high as the higher one).
class PlaylistGrid extends StatelessWidget {
  const PlaylistGrid({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var start = 0; start < children.length; start += 2) ...[
          if (start > 0) const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: children[start]),
              const SizedBox(width: 8),
              Expanded(
                child: start + 1 < children.length
                    ? children[start + 1]
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
