import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import 'app_tappable.dart';

/// A row of text tabs with a line under the one that is open (*Friends 12*,
/// *Requests 2*, *Sent*, *Find people*).
///
/// Figma: the Tabs component, 350 wide and 30 high. The tabs are spread over the
/// row, with the same space between them. Each one is a label (Inter Medium 12,
/// with a line of 20) and 10 pixels under it. The open tab is cyan with a line of
/// 2 pixels at the bottom; the others are soft grey.
///
/// ```dart
/// AppTabBar(
///   labels: ['Friends 12', 'Requests 2', 'Sent', 'Find people'],
///   selectedIndex: 0,
///   onSelected: (index) => setState(() => _tab = index),
/// )
/// ```
///
/// When the labels do not fit in the width (a narrow screen with big text), the
/// row is scaled down to fit: nothing is cut and nothing overflows.
///
/// Without [onSelected] a tap does nothing (the page of that tab is not built yet).
class AppTabBar extends StatelessWidget {
  const AppTabBar({
    super.key,
    required this.labels,
    required this.selectedIndex,
    this.onSelected,
  });

  /// The text of each tab.
  final List<String> labels;

  /// The tab that is open.
  final int selectedIndex;

  /// What happens when the user taps a tab (it gets the number of the tab).
  final ValueChanged<int>? onSelected;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // The row is as wide as the space (the tabs are spread over it). When the
        // labels are too long for that space (a narrow screen with big text), the
        // whole row gets a little smaller instead of running out of the screen.
        final room = constraints.hasBoundedWidth ? constraints.maxWidth : 0.0;
        return FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: room),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var index = 0; index < labels.length; index++)
                  _Tab(
                    label: labels[index],
                    isSelected: index == selectedIndex,
                    onTap: onSelected == null ? null : () => onSelected!(index),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tab = SizedBox(
      height: 30,
      child: DecoratedBox(
        decoration: BoxDecoration(
          // The line is inside the 30 pixels of the tab.
          border: isSelected
              ? const Border(
                  bottom: BorderSide(color: AppColors.accentCyan, width: 2),
                )
              : null,
        ),
        child: Align(
          alignment: Alignment.topLeft,
          child: Text(
            label,
            maxLines: 1,
            // Figma: Body/12/Medium with a line of 20.
            style: AppText.body12Medium.copyWith(
              height: 20 / 12,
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
      // The hand of the mouse, and the Tab and Enter keys of a computer. Without
      // [onTap] it is only the tab.
      child: AppTappable(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: tab,
      ),
    );
  }
}
