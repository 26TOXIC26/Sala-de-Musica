import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/name_line.dart';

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

  final String chipLabel;

  final String title;

  final String hostName;

  final String? hostId;

  final bool isPublic;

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
