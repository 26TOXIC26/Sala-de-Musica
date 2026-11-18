import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

class AppSegmentedControl extends StatelessWidget {
  const AppSegmentedControl({
    super.key,
    required this.labels,
    required this.selectedIndex,
    this.onSelected,
  });

  final List<String> labels;

  final int selectedIndex;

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
