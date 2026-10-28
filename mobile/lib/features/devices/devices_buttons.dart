import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';

/// A small button of the devices page with the look of Figma: one name for a screen
/// reader ([label]), a light veil under the finger, and pale (40%) without [onPressed].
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

  /// What a screen reader says, for example *Revoke Sara Chen*.
  final String label;

  /// What a tap does. `null` means: the button cannot be used now.
  final VoidCallback? onPressed;

  /// The roundness of the corners.
  final double radius;

  /// The content: the icon and the word.
  final Widget child;

  /// The color of the button. `null` means: none (only the content).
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

/// *Rescan*: loads the devices again. Figma (`1:2380`): a turning arrow of 10.7 and the
/// word in cyan (Inter Medium 12, a line of 16, tracking 0.24), 4 apart.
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

  /// Inter Medium 12, a line of 16, tracking 0.24 (the small words of the page).
  static TextStyle get smallMedium =>
      AppText.body12Medium.copyWith(height: 16 / 12, letterSpacing: 0.24);
}

/// *Revoke*: takes the control back from a friend. Figma (`1:2413`): the raised color,
/// corners of 8, 12 at the sides and 6 above and under, a light lift, a small crossed
/// hammer (10.5 x 11.1, light cyan) and the word (Inter Medium 12, light), 4 apart.
class RevokeButton extends StatelessWidget {
  const RevokeButton({
    super.key,
    required this.friendName,
    required this.onPressed,
  });

  /// The friend who loses the control (for a screen reader: *Revoke Sara Chen*).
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

/// *Delegate Control*: opens the choice of a friend and of what they may do. Figma
/// (`1:2445`): the main cyan, corners of 8, 16 at the sides and 8 above and under, the
/// shadow of a floating card, a person with a plus (14.7 x 10.7, dark) and the word
/// (Inter Semi Bold 14, a line of 20, tracking 0.14, dark), 6 apart.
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

/// The round button of a device in standby (Figma `1:2465`: the chip color, 37.7 x 40,
/// a power sign of 16.7 in the soft color). It removes the device from the list.
class RemoveDeviceButton extends StatelessWidget {
  const RemoveDeviceButton({
    super.key,
    required this.deviceName,
    required this.onPressed,
  });

  /// For a screen reader: *Remove Kitchen HomePod*.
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
