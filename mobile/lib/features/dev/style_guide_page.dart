import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

/// Writes a color as text: `#5FA8B3`, or `#5FA8B3 at 10%` when it is see-through.
String describeColor(Color color) {
  // `toARGB32()` packs the color in one number: alpha, red, green, blue.
  // `& 0xFFFFFF` keeps only red, green and blue.
  final rgb = color.toARGB32() & 0xFFFFFF;
  final hex = rgb.toRadixString(16).toUpperCase().padLeft(6, '0');
  final percent = (color.a * 100).round();
  return percent == 100 ? '#$hex' : '#$hex at $percent%';
}

/// Writes a text style as text, with the same numbers as Figma:
/// `Plus Jakarta Sans SemiBold · 22 px · line 28 · tracking -0.5`.
String describeTextStyle(TextStyle style) {
  // Flutter counts weights in hundreds: 400 is Regular, 600 is SemiBold.
  const weightNames = {400: 'Regular', 500: 'Medium', 600: 'SemiBold'};
  final weightNumber = style.fontWeight?.value;
  final weight = weightNames[weightNumber] ?? '$weightNumber';
  final italic = style.fontStyle == FontStyle.italic ? ' Italic' : '';

  // Flutter keeps the line height as "times the font size". Figma uses pixels,
  // so we multiply: 28 / 22 * 22 = 28.
  final height = style.height;
  final line = height == null ? 'auto' : _number(height * style.fontSize!);

  final tracking = style.letterSpacing ?? 0;

  return [
    '${style.fontFamily} $weight$italic',
    '${_number(style.fontSize!)} px',
    'line $line',
    // No tracking (0) is the normal case, so we do not write it.
    if (tracking != 0) 'tracking ${_number(tracking)}',
  ].join(' · ');
}

/// Writes a number without the noise of the computer: 28.000000000000004
/// becomes `28`, and 0.6 stays `0.6`.
String _number(double value) {
  final rounded = value.roundToDouble();
  return (value - rounded).abs() < 0.001 ? '${rounded.toInt()}' : '$value';
}

/// A page for us (the developers), not for the users.
///
/// It lists every text style and every color of the design with its Figma name
/// and its value, so we can check the app against Figma. It does not exist in
/// the release app (see `createRouter`). Its address is `AppRoutes.styleGuide`.
class StyleGuidePage extends StatelessWidget {
  const StyleGuidePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // The arrow goes back to the app (the Home tab).
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back to the app',
          onPressed: () => context.go(AppRoutes.home),
        ),
        title: const Text('Style guide'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ..._buildTextStyles(AppText.all),
            ..._buildColors(AppColors.all),
          ],
        ),
      ),
    );
  }

  /// The title, a short help, and one block for each text style.
  List<Widget> _buildTextStyles(List<FigmaTextStyle> styles) {
    return [
      Text('Text styles', style: AppText.title22),
      const SizedBox(height: 8),
      Text(
        '${styles.length} styles, copied from the Figma text styles. In Dart, '
        'the Figma style `Title/22/SemiBold` is written `AppText.title22`.',
        style: AppText.body14,
      ),
      const SizedBox(height: 8),
      Text(
        'Figma has more styles, but the others only change the line height. '
        'plan.md (part 4.3) says which one is which.',
        style: AppText.body12.copyWith(color: AppColors.textSoft),
      ),
      const SizedBox(height: 8),
      for (final entry in styles) _TextStyleRow(entry),
      const SizedBox(height: 32),
    ];
  }

  /// The title, a short help, and one row for each color.
  List<Widget> _buildColors(List<FigmaColor> colors) {
    return [
      Text('Colors', style: AppText.title22),
      const SizedBox(height: 8),
      Text(
        '${colors.length} colors, copied from the Figma variables '
        '"Music Room — Colors". In Dart, the Figma name `surface/card` '
        'is written `AppColors.surfaceCard`.',
        style: AppText.body14,
      ),
      const SizedBox(height: 8),
      Text(
        'Figma also has helper variables named like '
        '`action/primary/opacity-30` (the same color with 30% opacity). '
        'We do not copy them. In Dart we write '
        '`AppColors.actionPrimary.withValues(alpha: 0.3)`.',
        style: AppText.body12.copyWith(color: AppColors.textSoft),
      ),
      ..._buildRows(colors),
    ];
  }

  /// One row per color. A small title starts each group.
  List<Widget> _buildRows(List<FigmaColor> colors) {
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
              style: AppText.label.copyWith(color: AppColors.actionPrimary),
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

/// One text style: an example written in the style, its name in Dart, its
/// numbers, and its name in Figma.
class _TextStyleRow extends StatelessWidget {
  const _TextStyleRow(this.entry);

  final FigmaTextStyle entry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // A thin line between two styles.
          Divider(height: 1, color: AppColors.surfaceRaised),
          const SizedBox(height: 14),
          // The example, written in the style. This is what we compare to Figma.
          Text(entry.example, style: entry.style),
          const SizedBox(height: 6),
          Text(
            'AppText.${entry.dartName}',
            style: AppText.body12SemiBold.copyWith(
              color: AppColors.actionPrimary,
            ),
          ),
          // The numbers are read from the style itself, so they cannot lie.
          Text(
            describeTextStyle(entry.style),
            style: AppText.body12.copyWith(color: AppColors.textSoft),
          ),
          Text(
            'Figma: ${entry.figmaName}',
            style: AppText.body12.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

/// One color: a square with the color, its Figma name, and its value.
class _ColorRow extends StatelessWidget {
  const _ColorRow(this.entry);

  final FigmaColor entry;

  @override
  Widget build(BuildContext context) {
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
                Text(entry.name, style: AppText.body14),
                Text(
                  describeColor(entry.color),
                  style: AppText.body12.copyWith(color: AppColors.textSoft),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
