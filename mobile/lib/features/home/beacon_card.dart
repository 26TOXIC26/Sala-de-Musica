import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/name_line.dart';

/// The card of the Home page that shows one live room: a square with sound bars, a small
/// green badge (*120M AWAY* or *LIVE NOW*) and the words *Live Beacon*, the name of the
/// room, a line under it, and the button *Join*.
///
/// Figma: *Proximity Radar Banner* (`1:797`), 350 x 91: the card color, corners of 12, 16
/// inside, the shadow of a small floating thing, and a soft cyan glow in the corner at the
/// bottom right (a disc of 112, 24 out of the card, blurred). The square is 44 (the raised
/// color, corners of 8) with the sound bars of 18 x 20 in cyan; 16 after it the words: the
/// badge (the deep green, corners of 4, 6 and 2 inside, Inter Semi Bold 10 in capital
/// letters, a line of 15, tracking 0.25, the soft green) and 6 after it *Live Beacon*
/// (Inter Medium 12, a line of 16, soft); 2 under them the name (Inter Semi Bold 14, a line
/// of 20, tracking 0.14), and the line under it (Inter Regular 12, a line of 18, soft).
/// *Join* is at the top right: cyan, corners of 8, 14 and 8 inside, Inter Semi Bold 12 and
/// an arrow of 9.33, 4 apart, in the dark color, with a small cyan glow.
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

  /// The words of the green badge, for example *120 m away* or *Live now* (they are
  /// drawn in capital letters).
  final String badge;

  /// The name of the room.
  final String title;

  /// The line under the name (*Playing: Borderline · Tame Impala*). `null`: no line.
  final String? subtitle;

  /// The name of the host. When it is given, the line under the name is *Hosted by* and the
  /// name, and **replaces** [subtitle]; with the [hostId] the name is a link to the profile
  /// of the host (mini phase 8.5).
  final String? hostName;

  /// The id of the host.
  final String? hostId;

  /// What *Join* does.
  final VoidCallback? onJoin;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: radius,
        // A room that is live has a thin teal line, not the gray one of the other cards.
        border: Border.all(
          color: AppColors.actionPrimary.withValues(alpha: 0.3),
        ),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            // The cyan glow in the corner (Figma: a disc of 112, blur 12).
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

  /// Figma: Inter Regular 12, a line of 18, soft.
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

/// The square of 44 with the sound bars.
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
