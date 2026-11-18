import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

class RoomRadiusBox extends StatelessWidget {
  const RoomRadiusBox({
    super.key,
    required this.meters,
    required this.window,
    required this.onChanged,
  });

  static const double minMeters = 10;
  static const double maxMeters = 110;
  static const double stepMeters = 10;

  final double meters;

  final String window;

  final ValueChanged<double> onChanged;

  double get fraction =>
      ((meters - minMeters) / (maxMeters - minMeters)).clamp(0.0, 1.0);

  static double metersFor(double fraction) {
    final raw = minMeters + fraction.clamp(0.0, 1.0) * (maxMeters - minMeters);
    final steps = ((raw - minMeters) / stepMeters).round();
    return minMeters + steps * stepMeters;
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.backgroundPage,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _RadiusLine(meters: meters),
            const SizedBox(height: 10),
            _Bar(fraction: fraction, meters: meters, onChanged: onChanged),
            const SizedBox(height: 10),
            _WindowLine(window: window),
            const SizedBox(height: 10),
            const _Note(),
          ],
        ),
      ),
    );
  }
}

class _RadiusLine extends StatelessWidget {
  const _RadiusLine({required this.meters});

  final double meters;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 16,
      child: Row(
        children: [
          SvgPicture.asset(
            'assets/icons/radar_15.svg',
            width: 15,
            height: 14.325,
            colorFilter: const ColorFilter.mode(
              AppColors.statusSuccess,
              BlendMode.srcIn,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Voting radius',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.body12Medium.copyWith(
                height: 16 / 12,
                letterSpacing: 0.24,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${meters.round()} meters',
            maxLines: 1,
            style: AppText.body14SemiBold.copyWith(
              color: AppColors.statusSuccess,
              height: 16 / 14,
              letterSpacing: 0.28,
            ),
          ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.fraction,
    required this.meters,
    required this.onChanged,
  });

  final double fraction;
  final double meters;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        void moveTo(double x) {
          if (width <= 0) return;
          onChanged(RoomRadiusBox.metersFor(x / width));
        }

        void step(double by) {
          final next = (meters + by).clamp(
            RoomRadiusBox.minMeters,
            RoomRadiusBox.maxMeters,
          );
          if (next != meters) onChanged(next);
        }

        return Semantics(
          slider: true,
          container: true,
          label: 'Voting radius',
          value: '${meters.round()} meters',
          increasedValue:
              '${(meters + RoomRadiusBox.stepMeters).clamp(RoomRadiusBox.minMeters, RoomRadiusBox.maxMeters).round()} meters',
          decreasedValue:
              '${(meters - RoomRadiusBox.stepMeters).clamp(RoomRadiusBox.minMeters, RoomRadiusBox.maxMeters).round()} meters',
          onIncrease: () => step(RoomRadiusBox.stepMeters),
          onDecrease: () => step(-RoomRadiusBox.stepMeters),
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (details) => moveTo(details.localPosition.dx),
            onHorizontalDragUpdate: (details) =>
                moveTo(details.localPosition.dx),
            child: SizedBox(
              height: 8,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.surfaceTextField,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: fraction,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.statusSuccess,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const SizedBox(height: 8),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _WindowLine extends StatelessWidget {
  const _WindowLine({required this.window});

  final String window;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Active Window',
            maxLines: 1,
            style: AppText.body12.copyWith(
              color: AppColors.textSoft,
              letterSpacing: 0.12,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              window,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.body14SemiBold.copyWith(
                height: 16 / 14,
                letterSpacing: 0.28,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceTextField,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SvgPicture.asset(
              'assets/icons/info_15.svg',
              width: 13.3333,
              height: 15.3333,
              colorFilter: const ColorFilter.mode(
                AppColors.textWarning,
                BlendMode.srcIn,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: 5.42),
                child: Text(
                  'Listeners outside this area can tune into the live broadcast '
                  'but cannot cast democratic votes on upcoming tracks.',
                  style: AppText.body12.copyWith(
                    color: AppColors.textSoft,
                    height: 15 / 12,
                    letterSpacing: 0.12,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
