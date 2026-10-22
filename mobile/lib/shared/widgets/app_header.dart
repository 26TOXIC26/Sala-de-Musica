import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

/// The top of a tab page: the name of the app with a small green dot, the name
/// of the page under it, and a widget on the right (the picture of the user).
///
/// Figma: the frame "Header" of the 4 tab pages (390 x 64). The Profile page is
/// the first one that has it.
///
/// ```dart
/// AppHeader(title: 'Profile', trailing: AppAvatar(size: 32, image: photo))
/// ```
///
/// The header is 64 pixels high and as wide as the space it has, with 20 pixels
/// at both sides. Figma draws it a little see-through over the page; ours is the
/// color of the page, which looks the same until the page scrolls under it.
///
/// Not drawn (the app has nothing behind them yet): the cast icon of the
/// delegated device, and the dot that says the user is online.
class AppHeader extends StatelessWidget {
  const AppHeader({super.key, required this.title, this.trailing});

  /// The name of the page, under the name of the app.
  final String title;

  /// A widget on the right, for example an [AppAvatar]. `null` means: nothing.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            Expanded(
              child: Column(
                // The two lines (24 + 16) are in the middle of the 64 pixels.
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Figma: Plus Jakarta Sans SemiBold 18 — 24, tracking
                      // -0.45.
                      Text(
                        'Music Room',
                        maxLines: 1,
                        style: AppText.title18.copyWith(
                          height: 24 / 18,
                          letterSpacing: -0.45,
                        ),
                      ),
                      // Figma: 6.57 of space in the text box, then 3.99 before
                      // the dot.
                      const SizedBox(width: 10.56),
                      // The small green dot.
                      const SizedBox(
                        width: 8,
                        height: 8,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: AppColors.statusSuccess,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ],
                  ),
                  // Figma: Inter Medium 12 — 16, tracking 0.24, soft color.
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body12Medium.copyWith(
                      height: 16 / 12,
                      letterSpacing: 0.24,
                      color: AppColors.textSoft,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 8), trailing!],
          ],
        ),
      ),
    );
  }
}
