import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_image.dart';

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
              style: AppText.body12Medium.copyWith(
                color: AppColors.actionPrimary,
                letterSpacing: 0.24,
                height: 16 / 12,
              ),
            ),
            SvgPicture.asset('assets/icons/arrow_right.svg'),
          ],
        ),
      ),
    );
  }
}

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
          style: AppText.body14SemiBold.copyWith(
            letterSpacing: 0.14,
            height: 20 / 14,
          ),
        ),
        Text(
          'Playing • Floating Points',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.body12.copyWith(
            color: AppColors.textSoft,
            letterSpacing: 0.12,
          ),
        ),
      ],
    );
  }
}
