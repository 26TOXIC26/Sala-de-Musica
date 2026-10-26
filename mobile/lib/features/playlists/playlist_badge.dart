import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

/// The small pill on the corner of a playlist cover: *Private* with a lock, or *Public*
/// with a globe.
///
/// Figma: the Overlay of `1:2199` and `1:2220`: the page color at 80 percent over a blur of
/// 2, corners all round, 6 at the sides and 2 above and under, the icon, 4, and the words
/// (Inter Regular 10, a line of 15, in the main text color). It is 19 high.
class PlaylistBadge extends StatelessWidget {
  const PlaylistBadge({super.key, required this.isPublic});

  final bool isPublic;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
        child: ColoredBox(
          color: AppColors.backgroundPage.withValues(alpha: 0.80),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isPublic)
                  SvgPicture.asset(
                    'assets/icons/globe_10.svg',
                    width: 10,
                    height: 10,
                    colorFilter: const ColorFilter.mode(
                      AppColors.statusWarning,
                      BlendMode.srcIn,
                    ),
                  )
                else
                  SvgPicture.asset(
                    'assets/icons/lock_closed_11.svg',
                    width: 8,
                    height: 10.5,
                    colorFilter: const ColorFilter.mode(
                      AppColors.textSoft,
                      BlendMode.srcIn,
                    ),
                  ),
                const SizedBox(width: 4),
                Text(
                  isPublic ? 'Public' : 'Private',
                  maxLines: 1,
                  style: AppText.body10.copyWith(height: 15 / 10),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
