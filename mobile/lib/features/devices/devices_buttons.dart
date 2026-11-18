import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';

class DevicesTapArea extends StatelessWidget {
  const DevicesTapArea({
    super.key,
    required this.label,
    required this.onPressed,
    required this.radius,
    required this.child,
    this.color,
    this.shadows = const [],
  });

  final String label;

  final VoidCallback? onPressed;

  final double radius;

  final Widget child;

  final Color? color;

  final List<BoxShadow> shadows;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);
    return Semantics(
      container: true,
      button: true,
      enabled: onPressed != null,
      label: label,
      onTap: onPressed,
      child: ExcludeSemantics(
        child: Opacity(
          opacity: onPressed == null ? 0.4 : 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              borderRadius: borderRadius,
              boxShadow: shadows,
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: onPressed,
                borderRadius: borderRadius,
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RescanButton extends StatelessWidget {
  const RescanButton({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return DevicesTapArea(
      label: 'Rescan',
      onPressed: onPressed,
      radius: 4,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset('assets/icons/refresh_11.svg', height: 10.6667),
          const SizedBox(width: 4),
          Text(
            'Rescan',
            style: smallMedium.copyWith(color: AppColors.actionPrimary),
          ),
        ],
      ),
    );
  }

  static TextStyle get smallMedium =>
      AppText.body12Medium.copyWith(height: 16 / 12, letterSpacing: 0.24);
}

class RevokeButton extends StatelessWidget {
  const RevokeButton({
    super.key,
    required this.friendName,
    required this.onPressed,
  });

  final String friendName;

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return DevicesTapArea(
      label: 'Revoke $friendName',
      onPressed: onPressed,
      radius: 8,
      color: AppColors.surfaceRaised,
      shadows: AppShadows.buttonLift,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset('assets/icons/revoke_11.svg', height: 11.0833),
            const SizedBox(width: 4),
            Text(
              'Revoke',
              style: RescanButton.smallMedium.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DelegateControlButton extends StatelessWidget {
  const DelegateControlButton({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return DevicesTapArea(
      label: 'Delegate Control',
      onPressed: onPressed,
      radius: 8,
      color: AppColors.actionPrimary,
      shadows: AppShadows.floating,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset('assets/icons/person_add_15.svg', height: 10.6667),
            const SizedBox(width: 6),
            Text(
              'Delegate Control',
              style: AppText.body14SemiBold.copyWith(
                height: 20 / 14,
                letterSpacing: 0.14,
                color: AppColors.textOnPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class RemoveDeviceButton extends StatelessWidget {
  const RemoveDeviceButton({
    super.key,
    required this.deviceName,
    required this.onPressed,
  });

  final String deviceName;

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return DevicesTapArea(
      label: 'Remove $deviceName',
      onPressed: onPressed,
      radius: 999,
      color: AppColors.surfaceChip,
      child: SizedBox(
        width: 37.67,
        height: 40,
        child: Center(
          child: SvgPicture.asset('assets/icons/power_17.svg', height: 16.6667),
        ),
      ),
    );
  }
}
