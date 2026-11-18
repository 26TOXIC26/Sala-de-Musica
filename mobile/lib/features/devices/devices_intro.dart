import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import 'devices_buttons.dart';

class DevicesIntro extends StatelessWidget {
  const DevicesIntro({super.key, this.padding = phonePadding});

  final EdgeInsets padding;

  static const EdgeInsets phonePadding = EdgeInsets.fromLTRB(20, 16, 20, 8);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 20,
                  height: 20,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.surfaceSuccessDeep,
                    shape: BoxShape.circle,
                  ),
                  child: SvgPicture.asset(
                    'assets/icons/cast_12.svg',
                    height: 9.3333,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Text(
                'SPATIAL AUDIO MESH',
                style: AppText.label.copyWith(color: AppColors.statusSuccess),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Semantics(
            header: true,
            child: Text(
              'Delegated Music Control',
              style: AppText.title28.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: -0.42,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Share playback authority with friends without handing over your '
            'phone.',
            style: AppText.body14.copyWith(color: AppColors.textSoft),
          ),
        ],
      ),
    );
  }
}

class DevicesHeading extends StatelessWidget {
  const DevicesHeading({
    super.key,
    this.title = 'Active Sound Systems',
    required this.count,
    required this.onRescan,
    this.rescan = true,
  });

  final String title;

  final bool rescan;

  final int? count;

  final VoidCallback? onRescan;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 20,
      child: Row(
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: AppText.body14SemiBold.copyWith(
                height: 20 / 14,
                letterSpacing: 0.14,
              ),
            ),
          ),
          if (count case final count?) ...[
            const SizedBox(width: 4),
            Semantics(
              label: count == 1 ? '1 device' : '$count devices',
              child: ExcludeSemantics(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceCard,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    child: Text(
                      '$count',
                      style: RescanButton.smallMedium.copyWith(
                        color: AppColors.textSoft,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
          const Spacer(),
          if (rescan) RescanButton(onPressed: onRescan),
        ],
      ),
    );
  }
}

class DevicesSafetyNote extends StatelessWidget {
  const DevicesSafetyNote({super.key, this.padding = phonePadding});

  final EdgeInsets padding;

  static const EdgeInsets phonePadding = EdgeInsets.fromLTRB(20, 24, 20, 0);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.surfaceCard,
                shape: BoxShape.circle,
                boxShadow: AppShadows.buttonLift,
              ),
              child: SvgPicture.asset(
                'assets/icons/shield_heart_17.svg',
                height: 16.6667,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Protected Session Delegation',
            style: AppText.body14SemiBold.copyWith(
              height: 20 / 14,
              letterSpacing: 0.14,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'You can revoke access instantly at any moment.\n'
            'Handing over playback control never exposes\n'
            'passwords, private libraries, or linked credentials.',
            textAlign: TextAlign.center,
            style: AppText.body12.copyWith(
              letterSpacing: 0.12,
              color: AppColors.textSoft,
            ),
          ),
        ],
      ),
    );
  }
}
