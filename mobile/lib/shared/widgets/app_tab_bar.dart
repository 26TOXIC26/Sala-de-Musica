import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import 'app_tappable.dart';

class AppTabBar extends StatelessWidget {
  const AppTabBar({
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
    return LayoutBuilder(
      builder: (context, constraints) {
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
      child: AppTappable(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: tab,
      ),
    );
  }
}
