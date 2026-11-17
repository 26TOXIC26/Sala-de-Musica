import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_image.dart';

/// The card *NOW STREAMING NEARBY* under the headline of the Welcome page: a
/// small picture, a room name, what plays, and how many guests are there.
///
/// Figma: "Interactive Live Session Teaser Card" (`1:2535`): 350 x 82, corners
/// of 12, 14 pixels inside.
///
/// **It is a picture, not live data.** A user who is not signed in cannot read
/// the real events (plan 5.1), so the card always shows the room of the design.
/// It does nothing when it is tapped.
class WelcomeTeaserCard extends StatelessWidget {
  const WelcomeTeaserCard({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceChip,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const _Thumbnail(),
            const SizedBox(width: 12),
            const Expanded(child: _RoomTexts()),
            const SizedBox(width: 8),
            Text(
              '8 guests',
              // Figma: Inter Medium 12, tracking 0.24, a line of 16.
              style: AppText.body12Medium.copyWith(
                color: AppColors.actionPrimary,
                letterSpacing: 0.24,
                height: 16 / 12,
              ),
            ),
            // The arrow has its own 4 pixels of space on its left (the file is
            // 17.33 wide, the arrow itself 13.33).
            SvgPicture.asset('assets/icons/arrow_right.svg'),
          ],
        ),
      ),
    );
  }
}

/// The picture of the room, 44 pixels, with a cyan veil of 20%. Figma blends the
/// veil with the *overlay* mode (the layer is called "Overlay"), so the picture
/// stays dark and keeps its warm colors; a plain veil would turn it blue.
class _Thumbnail extends StatelessWidget {
  const _Thumbnail();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: 44,
        height: 44,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: AppColors.surfaceCard),
            ColorFiltered(
              colorFilter: ColorFilter.mode(
                AppColors.actionPrimary.withValues(alpha: 0.2),
                BlendMode.overlay,
              ),
              child: const AppImage(
                image: AssetImage('assets/images/teaser_thumbnail.jpg'),
                fit: BoxFit.cover,
                excludeFromSemantics: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// *≋ NOW STREAMING NEARBY*, the room name, and *Playing • Floating Points*:
/// 16, 20 and 18 pixels high, one under the other (54 pixels).
class _RoomTexts extends StatelessWidget {
  const _RoomTexts();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SvgPicture.asset('assets/icons/waveform.svg'),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                'NOW STREAMING NEARBY',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                // Figma: Inter Medium 12, tracking 0.3, a line of 16, in capital
                // letters.
                style: AppText.body12Medium.copyWith(
                  color: AppColors.statusSuccess,
                  letterSpacing: 0.3,
                  height: 16 / 12,
                ),
              ),
            ),
          ],
        ),
        Text(
          'Late Night Loft Radio',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          // Figma: Inter Semi Bold 14, tracking 0.14, a line of 20.
          style: AppText.body14SemiBold.copyWith(
            letterSpacing: 0.14,
            height: 20 / 14,
          ),
        ),
        Text(
          'Playing • Floating Points',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          // Figma: Inter Regular 12, tracking 0.12, a line of 18.
          style: AppText.body12.copyWith(
            color: AppColors.textSoft,
            letterSpacing: 0.12,
          ),
        ),
      ],
    );
  }
}
