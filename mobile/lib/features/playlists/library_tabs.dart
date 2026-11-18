import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_tappable.dart';
import '../../shared/widgets/mouse_drag_scroll.dart';

class LibraryTabs extends StatelessWidget {
  const LibraryTabs({
    super.key,
    required this.labels,
    required this.selectedIndex,
    this.onSelected,
    this.padding = 20,
  });

  final List<String> labels;

  final int selectedIndex;

  final ValueChanged<int>? onSelected;

  final double padding;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: MouseDragScroll(
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: padding),
          itemCount: labels.length,
          separatorBuilder: (context, index) => const SizedBox(width: 16),
          itemBuilder: (context, index) => Center(
            child: _Tab(
              label: labels[index],
              isSelected: index == selectedIndex,
              onTap: onSelected == null ? null : () => onSelected!(index),
            ),
          ),
        ),
      ),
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
    return Semantics(
      container: true,
      button: true,
      selected: isSelected,
      label: label,
      onTap: onTap,
      child: ExcludeSemantics(
        child: AppTappable(
          onTap: onTap,
          borderRadius: BorderRadius.circular(4),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  label,
                  maxLines: 1,
                  style: AppText.body14SemiBold.copyWith(
                    color: isSelected
                        ? AppColors.actionPrimary
                        : AppColors.textSoft,
                    height: 20 / 14,
                    letterSpacing: 0.14,
                  ),
                ),
              ),
              if (isSelected)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 2,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.actionPrimary,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
