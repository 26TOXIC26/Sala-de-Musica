import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_layout.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';

/// A top bar with an arrow that goes back, the title in the middle, and the picture of
/// the user. The page scrolls **under** it.
///
/// Figma: the header of the live room (`1:1355`) and of the devices page (`1:2360`),
/// the same one: 390 x 64, the page color at 85 percent over a blur of 12, a light
/// shadow under it. The arrow is in a round area of 44 that starts 12 from the edge
/// (the arrow itself is 11.8 x 20, in the soft color); then 8, the title (Plus Jakarta
/// Sans SemiBold 18, a line of 24, tracking -0.45) that takes the room that is left, 8,
/// and the picture of 32, 20 from the right edge. (This bar has no *MUSIC ROOM* line:
/// it is not the one of the Create Room page.)
///
/// On a wide window give the width of the page's content as [contentMaxWidth]: the
/// arrow and the picture then stand at the edges of that column (the same side room
/// as the page, `AppLayout.sideInset`), and the blur keeps the whole width. On a
/// phone it changes nothing.
class BackTopBar extends StatelessWidget {
  const BackTopBar({
    super.key,
    required this.title,
    required this.onBack,
    required this.trailing,
    this.contentMaxWidth,
  });

  final String title;

  /// What the arrow does.
  final VoidCallback onBack;

  /// The picture on the right, 32 wide (`MyAvatar`).
  final Widget trailing;

  /// The width of the content of the page, or `null`: the arrow 12 and the picture
  /// 20 from the edges, whatever the width.
  final double? contentMaxWidth;

  /// The round area of the arrow starts this much before the side room of the
  /// page (Figma: 12 instead of 20).
  static const double _arrowOffset = 8;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      // The shadow is outside of the clip below, so the clip does not cut it.
      decoration: BoxDecoration(boxShadow: AppShadows.liveHeader),
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: ColoredBox(
            color: AppColors.backgroundPage.withValues(alpha: 0.85),
            child: SafeArea(
              bottom: false,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final maxWidth = contentMaxWidth;
                  final side = maxWidth == null
                      ? 20.0
                      : AppLayout.sideInset(
                          constraints.maxWidth,
                          maxWidth: maxWidth,
                        );
                  return _row(side);
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(double side) {
    return SizedBox(
      height: 64,
      child: Padding(
        padding: EdgeInsets.only(left: side - _arrowOffset, right: side),
        child: Row(
          children: [
            _BackButton(onPressed: onBack),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppText.title18.copyWith(
                  height: 24 / 18,
                  letterSpacing: -0.45,
                ),
              ),
            ),
            const SizedBox(width: 8),
            trailing,
          ],
        ),
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: IconButton(
        tooltip: 'Back',
        onPressed: onPressed,
        padding: EdgeInsets.zero,
        icon: SvgPicture.asset(
          'assets/icons/chevron_left_20.svg',
          width: 11.775,
          height: 20,
          colorFilter: const ColorFilter.mode(
            AppColors.textSoft,
            BlendMode.srcIn,
          ),
        ),
      ),
    );
  }
}
