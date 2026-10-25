import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

/// The box of the rule *Location + Time Restricted*: the radius in which a person can
/// vote (a bar that the user drags), the window of time, and a note.
///
/// Figma: `1:1301`, the page color, corners of 12, 12 inside. From the top: a line of
/// 16 (a green radar of 15, 8, *Voting radius* in Inter Medium 12 with a tracking of
/// 0.24, and the number on the right in Inter SemiBold 14, a line of 16, tracking 0.28,
/// green), then 10 and the bar (8 high: the text-field color, filled in green), then 10,
/// 4 and the line *Active Window* (Inter Regular 12, a line of 18, soft) with the hours
/// on the right (Inter SemiBold 14, a line of 16, tracking 0.28), then 10 and the note
/// (the text-field color, corners of 8, 8 inside, a small info icon, Inter Regular 12 with
/// a line of 15).
///
/// The bar goes from [minMeters] to [maxMeters] in steps of [stepMeters]. Figma shows 50
/// meters at 40 percent of the bar, which is what 10 to 110 gives. The user drags on the
/// bar (or taps it); a screen reader can raise and lower the value.
///
/// **Not drawn:** the words *Proximity Rig* (hardware): the line says *Voting radius*.
class RoomRadiusBox extends StatelessWidget {
  const RoomRadiusBox({
    super.key,
    required this.meters,
    required this.window,
    required this.onChanged,
  });

  /// The smallest radius, the biggest one, and the step, in meters.
  static const double minMeters = 10;
  static const double maxMeters = 110;
  static const double stepMeters = 10;

  /// The radius now, in meters.
  final double meters;

  /// The window of time, already written (`8:00 PM – 1:00 AM`).
  final String window;

  /// Called with the new radius when the user moves the bar.
  final ValueChanged<double> onChanged;

  /// How much of the bar is filled for [meters]: 0 at the smallest radius, 1 at the
  /// biggest one.
  double get fraction =>
      ((meters - minMeters) / (maxMeters - minMeters)).clamp(0.0, 1.0);

  /// The radius for a place on the bar: [fraction] from 0 to 1 gives a radius in
  /// steps of [stepMeters].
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

/// *Voting radius* and the number of meters.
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

/// The bar of the radius: 8 high in a place of 8 that takes the touches. It moves with
/// a drag and with a tap, and a screen reader hears a slider.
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

/// *Active Window* and the hours. 4 more above, like Figma.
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

/// The note: who can listen but not vote.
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
