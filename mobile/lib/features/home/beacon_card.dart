import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/name_line.dart';

class BeaconCard extends StatelessWidget {
  const BeaconCard({
    super.key,
    required this.badge,
    required this.title,
    this.subtitle,
    this.hostName,
    this.hostId,
    this.onJoin,
  });

  final String badge;

  final String title;

  final String? subtitle;

  final String? hostName;

  final String? hostId;

  final VoidCallback? onJoin;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: radius,
        border: Border.all(
          color: AppColors.actionPrimary.withValues(alpha: 0.3),
        ),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            Positioned(
              right: -24,
              bottom: -24,
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: SizedBox(
                  width: 112,
                  height: 112,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.surfaceTealTint,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _SoundSquare(),
                  const SizedBox(width: 16),
                  Expanded(child: _words()),
                  const SizedBox(width: 6),
                  _JoinButton(roomName: title, onPressed: onJoin),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static TextStyle get _lineStyle =>
      AppText.body12.copyWith(letterSpacing: 0.12, color: AppColors.textSoft);

  Widget _words() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.surfaceSuccessDeep,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Text(
                  badge.toUpperCase(),
                  style: AppText.body10.copyWith(
                    fontWeight: FontWeight.w600,
                    height: 15 / 10,
                    letterSpacing: 0.25,
                    color: AppColors.textSuccessSoft,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                'Live Beacon',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body12Medium.copyWith(
                  height: 16 / 12,
                  letterSpacing: 0.24,
                  color: AppColors.textSoft,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.body14SemiBold.copyWith(
            height: 20 / 14,
            letterSpacing: 0.14,
          ),
        ),
        if (hostName != null)
          NameLine(
            before: 'Hosted by ',
            name: hostName!,
            userId: hostId,
            style: _lineStyle,
          )
        else if (subtitle != null)
          Text(
            subtitle!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _lineStyle,
          ),
      ],
    );
  }
}

class _SoundSquare extends StatelessWidget {
  const _SoundSquare();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfaceRaised,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(
          child: SvgPicture.asset(
            'assets/icons/waveform_17.svg',
            height: 20,
            colorFilter: const ColorFilter.mode(
              AppColors.accentCyan,
              BlendMode.srcIn,
            ),
          ),
        ),
      ),
    );
  }
}

class _JoinButton extends StatelessWidget {
  const _JoinButton({required this.roomName, required this.onPressed});

  final String roomName;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(8);
    return Semantics(
      button: true,
      label: 'Join $roomName',
      onTap: onPressed,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.actionPrimary,
          borderRadius: radius,
          boxShadow: AppShadows.createButtonGlow,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onPressed,
            borderRadius: radius,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                children: [
                  Text(
                    'Join',
                    style: AppText.body12SemiBold.copyWith(
                      height: 16 / 12,
                      letterSpacing: 0.24,
                      color: AppColors.textOnPrimary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  SvgPicture.asset(
                    'assets/icons/arrow_right_9.svg',
                    height: 9.33333,
                    colorFilter: const ColorFilter.mode(
                      AppColors.textOnPrimary,
                      BlendMode.srcIn,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
