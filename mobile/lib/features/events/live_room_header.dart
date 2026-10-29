import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/name_line.dart';

/// The top of the live room page, under the bar: a chip (*LIVE ROOM*), the name of the
/// room, who hosts it, and a line about the voting.
///
/// Figma: `1:1366`, 350 wide, 107 high: the chip (24: the card color, a cyan dot of 8,
/// 4, the words in Inter SemiBold 12, tracking 0.3), 4, the title (Plus Jakarta Sans
/// Bold 28, a line of 35, tracking -0.7), 4, then the meta lines (38): *Hosted by* and
/// the name, a dot, *Public Room*; and under them the line *Voting active* with a small
/// icon, in the warning color.
///
/// **Not drawn:** the number of listeners on the right of the chip (the backend does not
/// count them), and *& Marcus* (a room has one host).
class LiveRoomHeader extends StatelessWidget {
  const LiveRoomHeader({
    super.key,
    this.chipLabel = 'LIVE ROOM',
    required this.title,
    required this.hostName,
    this.hostId,
    required this.isPublic,
    this.votingLabel,
  });

  /// The words of the chip.
  final String chipLabel;

  /// The name of the room.
  final String title;

  /// The name of the host.
  final String hostName;

  /// The id of the host. With it the name is a link to their profile (mini phase 8.5).
  final String? hostId;

  /// *Public Room* or *Private Room*.
  final bool isPublic;

  /// The line with the icon (`Voting active`). `null` leaves it out.
  final String? votingLabel;

  @override
  Widget build(BuildContext context) {
    final voting = votingLabel;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Chip(label: chipLabel),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
            title,
            // Plus Jakarta Sans Bold 28, a line of 35, tracking -0.7.
            style: AppText.title28.copyWith(
              fontWeight: FontWeight.w700,
              height: 35 / 28,
              letterSpacing: -0.7,
            ),
          ),
        ),
        const SizedBox(height: 4),
        _Meta(hostName: hostName, hostId: hostId, isPublic: isPublic),
        if (voting != null) ...[
          const SizedBox(height: 3.75),
          _Voting(label: voting),
        ],
      ],
    );
  }
}

/// The chip *LIVE ROOM*: the card color, 10 and 4 inside, a cyan dot.
class _Chip extends StatelessWidget {
  const _Chip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 8,
              height: 8,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.actionPrimary,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Text(
              label.toUpperCase(),
              maxLines: 1,
              // Inter SemiBold 12, a line of 16, tracking 0.3, cyan.
              style: AppText.body12SemiBold.copyWith(
                color: AppColors.actionPrimary,
                height: 16 / 12,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// *Hosted by Name • Public Room*.
class _Meta extends StatelessWidget {
  const _Meta({
    required this.hostName,
    required this.hostId,
    required this.isPublic,
  });

  final String hostName;
  final String? hostId;
  final bool isPublic;

  @override
  Widget build(BuildContext context) {
    final soft = AppText.body12.copyWith(
      color: AppColors.textSoft,
      letterSpacing: 0.12,
    );
    return Row(
      children: [
        Text('Hosted by', style: soft),
        const SizedBox(width: 4),
        Flexible(
          child: NameLine(
            name: hostName,
            userId: hostId,
            // Inter Medium 12, a line of 16, tracking 0.24.
            style: AppText.body12Medium.copyWith(
              height: 16 / 12,
              letterSpacing: 0.24,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '•',
          style: AppText.body12.copyWith(
            color: AppColors.textMuted,
            height: 16 / 12,
          ),
        ),
        const SizedBox(width: 8),
        Text(isPublic ? 'Public Room' : 'Private Room', style: soft),
      ],
    );
  }
}

/// The small line *Voting active*, in the warning color, with an icon.
class _Voting extends StatelessWidget {
  const _Voting({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SvgPicture.asset(
          'assets/icons/vote_9.svg',
          width: 9,
          height: 9.738,
          colorFilter: const ColorFilter.mode(
            AppColors.textWarning,
            BlendMode.srcIn,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          maxLines: 1,
          // Inter Medium 12, a line of 16, tracking 0.24, in the warning color.
          style: AppText.body12Medium.copyWith(
            color: AppColors.textWarning,
            height: 16 / 12,
            letterSpacing: 0.24,
          ),
        ),
      ],
    );
  }
}
