import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// Writes a color as text: `#5FA8B3`, or `#5FA8B3 at 10%` when it is see-through.
String describeColor(Color color) {
  // `toARGB32()` packs the color in one number: alpha, red, green, blue.
  // `& 0xFFFFFF` keeps only red, green and blue.
  final rgb = color.toARGB32() & 0xFFFFFF;
  final hex = rgb.toRadixString(16).toUpperCase().padLeft(6, '0');
  final percent = (color.a * 100).round();
  return percent == 100 ? '#$hex' : '#$hex at $percent%';
}

/// A page for us (the developers), not for the users.
///
/// It lists every color of the design with its Figma name and its value, so
/// we can check the app against Figma. It does not exist in the release app
/// (see `MusicRoomApp`).
class StyleGuidePage extends StatelessWidget {
  const StyleGuidePage({super.key});

  /// The address of this page.
  static const String routeName = '/dev';

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = AppColors.all;

    return Scaffold(
      // No back arrow: this page is where the app starts while we develop.
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Style guide'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Colors', style: textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(
              '${colors.length} colors, copied from the Figma variables '
              '"Music Room — Colors". In Dart, the Figma name `surface/card` '
              'is written `AppColors.surfaceCard`.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Figma also has helper variables named like '
              '`action/primary/opacity-30` (the same color with 30% opacity). '
              'We do not copy them. In Dart we write '
              '`AppColors.actionPrimary.withValues(alpha: 0.3)`.',
              style: textTheme.bodySmall,
            ),
            ..._buildRows(context, colors),
          ],
        ),
      ),
    );
  }

  /// One row per color. A small title starts each group.
  List<Widget> _buildRows(BuildContext context, List<FigmaColor> colors) {
    final rows = <Widget>[];
    String? lastGroup;

    for (final entry in colors) {
      // The first part of a Figma name is its group: `surface/card` is in `surface`.
      final group = entry.name.split('/').first;
      if (group != lastGroup) {
        rows.add(
          Padding(
            padding: const EdgeInsets.only(top: 24, bottom: 4),
            child: Text(
              group.toUpperCase(),
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: Theme.of(context).colorScheme.primary),
            ),
          ),
        );
        lastGroup = group;
      }
      rows.add(_ColorRow(entry));
    }
    return rows;
  }
}

/// One color: a square with the color, its Figma name, and its value.
class _ColorRow extends StatelessWidget {
  const _ColorRow(this.entry);

  final FigmaColor entry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          // The square. A thin line around it makes the dark colors visible.
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: entry.color,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: AppColors.textMuted.withValues(alpha: 0.5),
              ),
            ),
          ),
          const SizedBox(width: 16),
          // `Expanded` gives the text all the space that is left in the row.
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.name, style: textTheme.bodyLarge),
                Text(
                  describeColor(entry.color),
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSoft,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
