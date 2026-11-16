import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_tappable.dart';
import '../../shared/widgets/mouse_drag_scroll.dart';

/// The tabs of the Library (*Your Playlists*, *Shared With You*, *Recently Edited*,
/// *Public Crates*): a row of words that **scrolls sideways**, with a line of 2 under the
/// one that is open.
///
/// Figma: `1:2110`, 36 high and as wide as the screen. The first word starts 20 from the
/// edge, the words are 16 apart, and the last one goes out of the screen (the row scrolls).
/// Each tab is 28 high, in the middle of the 36: the word (Inter Semi Bold 14, a line of
/// 20, tracking 0.14) and 8 under it; the open tab is cyan and has a line of 2 (round) at
/// its foot, as wide as the word; the others are soft grey.
///
/// On a wide page the row stays as wide as the page, and [padding] puts the first word at
/// the edge of the content of the page (the cards under it start there too). A mouse can
/// drag the row like a finger (a narrow window of a computer hides the last tab).
class LibraryTabs extends StatelessWidget {
  const LibraryTabs({
    super.key,
    required this.labels,
    required this.selectedIndex,
    this.onSelected,
    this.padding = 20,
  });

  final List<String> labels;

  /// The tab that is open.
  final int selectedIndex;

  /// What happens when the user taps a tab (it gets the number of the tab). Without it a
  /// tap does nothing.
  final ValueChanged<int>? onSelected;

  /// The space before the first word and after the last one: the 20 of Figma on a phone.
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
        // The mouse shows a hand over the tab, and the Tab key of a computer reaches it.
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
                  // Inter Semi Bold 14, a line of 20, tracking 0.14.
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
