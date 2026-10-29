import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../data/person.dart';
import '../../shared/widgets/name_line.dart';
import 'devices_buttons.dart';

/// The three looks of a [DeviceCard]. Figma (`1:2360`) draws one card of each.
enum DeviceCardLook {
  /// Online, and a friend has some control of it: the chip color, a green dot on the
  /// icon, a speaker. Figma: *Device 1: Sara Chen Delegated* (`1:2384`).
  shared,

  /// Online, and only its owner controls it: the card color, a cyan tick on a teal
  /// icon. Figma: *Device 2: Host Controlled* (`1:2418`).
  host,

  /// Not connected: a dim card (85%) with no shadow. Figma: *Device 3: Kitchen HomePod
  /// (Standby)* (`1:2451`).
  standby,
}

/// One device of the devices page: a phone or a browser where the user is logged in.
///
/// The top part is the icon (48), the name (Plus Jakarta Sans SemiBold 18, a line of
/// 24), the pill *Online* or *Standby*, and a small [line]. Under it, when they are
/// given: the friends who control the device ([delegates], `DelegateRow`s), and the row
/// of *Delegate Control* ([onDelegate], with a [footnote] on its left). A device in
/// standby has the round button that removes it on its right ([onRemove]).
///
/// Figma draws a pill with the kind of the link (*Wi-Fi Hi-Fi*, *Bluetooth Active*)
/// and its quality (*24-bit / 96kHz Flac*): the app has no such data, so the pill says
/// if the device is connected, in green for every connected device.
class DeviceCard extends StatelessWidget {
  const DeviceCard({
    super.key,
    required this.look,
    required this.name,
    required this.line,
    this.owner,
    this.delegates = const [],
    this.footnote,
    this.onDelegate,
    this.onRemove,
    this.removing = false,
    this.controls,
  });

  final DeviceCardLook look;

  /// The name of the device, for example *Pixel 8*.
  final String name;

  /// The small line under the pill: what the device plays, who controls it, or when it
  /// was seen.
  final String line;

  /// The friend who owns the device, for a device that is shared with the user. With it the
  /// line starts with their name, as a link to their profile, and a dot (mini phase 8.6):
  /// *Hanna Host · Playing Borderline*.
  final Person? owner;

  /// The rows of the friends who control the device.
  final List<Widget> delegates;

  /// The small text on the left of *Delegate Control* (for example *This device*).
  final String? footnote;

  /// What *Delegate Control* does. `null` means: no such row.
  final VoidCallback? onDelegate;

  /// What the round button of a device in standby does. `null` means: no button.
  final VoidCallback? onRemove;

  /// The device is being removed: the round button is pale until the backend answers.
  final bool removing;

  /// The last row of a device that a friend gave to the user (`SharedControls`): it
  /// takes the place of the row of *Delegate Control*.
  final Widget? controls;

  @override
  Widget build(BuildContext context) {
    final standby = look == DeviceCardLook.standby;
    final card = DecoratedBox(
      decoration: BoxDecoration(
        color: switch (look) {
          DeviceCardLook.shared => AppColors.surfaceChip,
          DeviceCardLook.host => AppColors.surfaceCard,
          DeviceCardLook.standby => AppColors.surfaceTextField,
        },
        borderRadius: BorderRadius.circular(12),
        boxShadow: standby ? null : AppShadows.floating,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            standby ? _standbyTop() : _top(),
            for (final row in delegates) ...[const SizedBox(height: 16), row],
            if (controls case final controls?) ...[
              const SizedBox(height: 16),
              controls,
            ] else if (onDelegate case final onDelegate?) ...[
              const SizedBox(height: 16),
              _DelegateRow(footnote: footnote, onDelegate: onDelegate),
            ],
          ],
        ),
      ),
    );
    return Semantics(
      container: true,
      child: standby ? Opacity(opacity: 0.85, child: card) : card,
    );
  }

  /// The top of a connected device: the icon, then the name over the pill (4 apart),
  /// and the line with its icon 2 under them.
  Widget _top() {
    final shared = look == DeviceCardLook.shared;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _DeviceIcon(look: look),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Name(name),
              const SizedBox(height: 4),
              const _StatePill(online: true),
              const SizedBox(height: 2),
              Row(
                children: [
                  // Only for the eyes: a picture in the group of the card would make
                  // the whole card an image, and a screen reader would lose its words
                  // (found in a real Chrome in 7.5).
                  ExcludeSemantics(
                    child: shared
                        ? SvgPicture.asset(
                            'assets/icons/wifi_12.svg',
                            height: 8.5,
                          )
                        : SvgPicture.asset(
                            'assets/icons/broadcast_10.svg',
                            height: 7.075,
                          ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(child: _Line(line, owner: owner)),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// The top of a device in standby: the icon, the name and the pill side by side
  /// (8.5 apart; under the name, 4 lower, when they do not fit) over the line, and the
  /// round button on the right.
  Widget _standbyTop() {
    return Row(
      children: [
        const _DeviceIcon(look: DeviceCardLook.standby),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 4,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 4.5),
                    child: _Name(name),
                  ),
                  const _StatePill(online: false),
                ],
              ),
              _Line(line, owner: owner),
            ],
          ),
        ),
        if (onRemove case final onRemove?)
          RemoveDeviceButton(
            deviceName: name,
            onPressed: removing ? null : onRemove,
          ),
      ],
    );
  }
}

/// The icon of a device: a square of 48 with corners of 8 and a picture in the middle,
/// and a small round sign on its corner (Figma: a green dot at the top right for a
/// shared device, a cyan tick at the bottom right for a device of its owner only).
class _DeviceIcon extends StatelessWidget {
  const _DeviceIcon({required this.look});

  final DeviceCardLook look;

  @override
  Widget build(BuildContext context) {
    // The pictures keep their own proportions: only their height is given.
    final (Color background, String asset, double height) = switch (look) {
      DeviceCardLook.shared => (
        AppColors.surfaceCard,
        'assets/icons/speaker_box_20.svg',
        20,
      ),
      DeviceCardLook.host => (
        AppColors.effectTealGlow,
        'assets/icons/studio_monitor_20.svg',
        16,
      ),
      DeviceCardLook.standby => (
        AppColors.surfaceChip,
        'assets/icons/antenna_20.svg',
        20,
      ),
    };
    return ExcludeSemantics(
      child: SizedBox(
        width: 48,
        height: 48,
        child: Stack(
          // The sign goes 4 out of the square.
          clipBehavior: Clip.none,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(child: SvgPicture.asset(asset, height: height)),
            ),
            if (look == DeviceCardLook.shared)
              const Positioned(
                top: -4,
                right: -4,
                child: _CornerSign(
                  color: AppColors.statusSuccess,
                  ring: AppColors.surfaceChip,
                  child: SizedBox.square(
                    dimension: 6,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.textOnSuccess,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ),
            if (look == DeviceCardLook.host)
              Positioned(
                bottom: -4,
                right: -4,
                child: _CornerSign(
                  color: AppColors.actionPrimary,
                  ring: AppColors.surfaceCard,
                  child: SvgPicture.asset(
                    'assets/icons/check_mark_7.svg',
                    height: 5.0104,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A round sign of 14 with a ring of 2 in the color of the card around it.
class _CornerSign extends StatelessWidget {
  const _CornerSign({
    required this.color,
    required this.ring,
    required this.child,
  });

  final Color color;
  final Color ring;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 14,
      height: 14,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: AppShadows.ring(ring),
      ),
      child: child,
    );
  }
}

class _Name extends StatelessWidget {
  const _Name(this.name);

  final String name;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      header: true,
      child: Text(
        name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppText.title18.copyWith(height: 24 / 18, letterSpacing: -0.09),
      ),
    );
  }
}

/// *Online* (deep green, soft green text) or *Standby* (chip color, muted text): 8 at
/// the sides, 2 above and under, Inter Medium 12 with a line of 16.
class _StatePill extends StatelessWidget {
  const _StatePill({required this.online});

  final bool online;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: online ? AppColors.surfaceSuccessDeep : AppColors.surfaceChip,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Text(
          online ? 'Online' : 'Standby',
          style: RescanButton.smallMedium.copyWith(
            color: online ? AppColors.textSuccessSoft : AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}

/// The small line: Inter Regular 12, a line of 18, tracking 0.12, soft.
class _Line extends StatelessWidget {
  const _Line(this.text, {this.owner});

  final String text;
  final Person? owner;

  @override
  Widget build(BuildContext context) {
    final style = AppText.body12.copyWith(
      letterSpacing: 0.12,
      color: AppColors.textSoft,
    );
    final person = owner;
    if (person != null) {
      return NameLine(
        name: person.name,
        after: ' · $text',
        userId: person.id,
        style: style,
      );
    }
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
  }
}

/// The last row of a card (Figma `1:2440`, 4 under the space of 16): a green dot and a
/// small text on the left, *Delegate Control* on the right.
class _DelegateRow extends StatelessWidget {
  const _DelegateRow({required this.footnote, required this.onDelegate});

  final String? footnote;
  final VoidCallback onDelegate;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          if (footnote case final footnote?) ...[
            const ExcludeSemantics(
              child: SizedBox(
                width: 6.11,
                height: 8,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.statusSuccess,
                    borderRadius: BorderRadius.all(Radius.circular(999)),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                footnote,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.body12.copyWith(
                  letterSpacing: 0.12,
                  color: AppColors.textSoft,
                ),
              ),
            ),
            const SizedBox(width: 8),
          ] else
            const Spacer(),
          DelegateControlButton(onPressed: onDelegate),
        ],
      ),
    );
  }
}
