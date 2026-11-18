import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';

class EventsIntro extends StatelessWidget {
  const EventsIntro({super.key, this.onRadar, this.search});

  final VoidCallback? onRadar;

  final Widget? search;

  static const double textsMaxWidth = 280;

  static const double searchGapBefore = 24;
  static const double searchGapAfter = 12;

  static const double radarSize = 40;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: textsMaxWidth),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Discover Events',
                    style: AppText.title22.copyWith(
                      height: 30 / 22,
                      letterSpacing: -0.22,
                    ),
                  ),
                  Text(
                    'Live social rooms, proximity beats, and shared queues',
                    style: AppText.body12.copyWith(
                      color: AppColors.textSoft,
                      letterSpacing: 0.12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (search != null) ...[
          const SizedBox(width: searchGapBefore),
          search!,
          const SizedBox(width: searchGapAfter),
        ],
        _RadarButton(onPressed: onRadar ?? () {}),
      ],
    );
  }
}

class _RadarButton extends StatelessWidget {
  const _RadarButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      enabled: true,
      label: 'Nearby radar',
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          boxShadow: AppShadows.subtle,
        ),
        child: Material(
          color: AppColors.surfaceChip,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: EventsIntro.radarSize,
              height: EventsIntro.radarSize,
              child: Center(
                child: SvgPicture.asset(
                  'assets/icons/radar_17.svg',
                  width: 16.6667,
                  height: 11.7917,
                  colorFilter: const ColorFilter.mode(
                    AppColors.actionPrimary,
                    BlendMode.srcIn,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
