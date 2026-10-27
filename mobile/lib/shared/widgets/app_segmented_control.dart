import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

/// A few options in a dark track, one of them chosen (*Editor* | *Viewer*).
///
/// Figma: the Tabs component `04 Editor` (`17:51395`), as wide as the space it has and 48 high:
/// the page color, round corners of 12, 4 inside, and the options 4 apart and as wide as each
/// other. An option is 40 high with round corners of 8 and its words in the middle (Inter
/// Medium 14). The chosen option has the raised color and cyan words; the others have no color
/// and soft words.
///
/// ```dart
/// AppSegmentedControl(
///   labels: ['Editor', 'Viewer'],
///   selectedIndex: _role,
///   onSelected: (index) => setState(() => _role = index),
/// )
/// ```
///
/// Without [onSelected] a tap does nothing (the choice is fixed for now, for example while a
/// call is on its way).
class AppSegmentedControl extends StatelessWidget {
  const AppSegmentedControl({
    super.key,
    required this.labels,
    required this.selectedIndex,
    this.onSelected,
  });

  /// The words of the options.
  final List<String> labels;

  /// The option that is chosen.
  final int selectedIndex;

  /// What a tap on an option does (it gets the number of the option).
  final ValueChanged<int>? onSelected;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.backgroundPage,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          children: [
            for (var index = 0; index < labels.length; index++) ...[
              if (index > 0) const SizedBox(width: 4),
              Expanded(
                child: _Option(
                  label: labels[index],
                  isSelected: index == selectedIndex,
                  onTap: onSelected == null ? null : () => onSelected!(index),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final option = SizedBox(
      height: 40,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.surfaceRaised
              : AppColors.surfaceTransparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.body14Medium.copyWith(
              color: isSelected ? AppColors.accentCyan : AppColors.textSoft,
            ),
          ),
        ),
      ),
    );
    return Semantics(
      button: true,
      selected: isSelected,
      onTap: onTap,
      excludeSemantics: true,
      label: label,
      child: onTap == null
          ? option
          : MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(onTap: onTap, child: option),
            ),
    );
  }
}
