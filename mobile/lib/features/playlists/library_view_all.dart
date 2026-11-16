import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_tappable.dart';

/// The cyan link at the right of a section heading, with a small arrow: *View all (10)*.
///
/// Figma: the Button of `1:2190`, 16 high: the words (Inter Medium 12, a line of 16,
/// tracking 0.24) and, 2 after them, an arrow of 4.3 x 7. Both are the main cyan.
class LibraryViewAll extends StatelessWidget {
  const LibraryViewAll({super.key, required this.text, this.onTap});

  final String text;

  /// What a tap does. `null` means that it does nothing yet.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: text,
      onTap: onTap,
      child: ExcludeSemantics(
        // The mouse shows a hand over the link, and the Tab key of a computer reaches it.
        child: AppTappable(
          onTap: onTap,
          borderRadius: BorderRadius.circular(4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                text,
                maxLines: 1,
                style: AppText.body12Medium.copyWith(
                  color: AppColors.actionPrimary,
                  height: 16 / 12,
                  letterSpacing: 0.24,
                ),
              ),
              const SizedBox(width: 2),
              SvgPicture.asset(
                'assets/icons/chevron_right_7.svg',
                width: 4.31667,
                height: 7,
                colorFilter: const ColorFilter.mode(
                  AppColors.actionPrimary,
                  BlendMode.srcIn,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
