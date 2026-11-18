import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../data/person.dart';
import '../../shared/widgets/name_line.dart';
import 'devices_buttons.dart';

enum DeviceCardLook { shared, host, standby }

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

  final String name;

  final String line;

  final Person? owner;

  final List<Widget> delegates;

  final String? footnote;

  final VoidCallback? onDelegate;

  final VoidCallback? onRemove;

  final bool removing;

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

class _DeviceIcon extends StatelessWidget {
  const _DeviceIcon({required this.look});

  final DeviceCardLook look;

  @override
  Widget build(BuildContext context) {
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
