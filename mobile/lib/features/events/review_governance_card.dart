import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import 'review_card.dart';
import 'voting_rule.dart';

/// The card *Voting & Democratic Governance* of the review page: what the rule is, who
/// can find the room, and a few words that say what the rule does.
///
/// Figma: `1:345`, 350 wide, 16 around the content and 16 between its blocks. The first
/// block has a tile of 32, the title in two lines of 20, the line *Queue curation
/// protocol* and a green pill on the right. Under it two small boxes side by side (8
/// apart, the chip color) and a dark box with a green shield and a longer text.
///
/// **Different from Figma:** the pill says what the rule is (*Open*, *Curated*,
/// *Geofence*) and not *IoT Geofence*; the second box says if the room is public or
/// private and not *Promotion Mark 20 Upvotes* (the backend has no such rule); and the
/// line about the *12-second crossfade* is left out (the backend has none).
class ReviewGovernanceCard extends StatelessWidget {
  const ReviewGovernanceCard({
    super.key,
    required this.rule,
    required this.isPublic,
    required this.radiusMeters,
  });

  final VotingRule rule;

  /// Public or private room.
  final bool isPublic;

  /// The radius of the rule *Location + Time Restricted*, in meters.
  final double radiusMeters;

  @override
  Widget build(BuildContext context) {
    final meters = radiusMeters.round();
    final isGeo = rule == VotingRule.locationAndTime;
    return ReviewCard(
      shadows: AppShadows.playerHeader,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Title(pill: rule.tag ?? 'Geofence'),
            const SizedBox(height: 16),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _PolicyBox(
                      label: 'Voting Rule',
                      iconAsset: isGeo
                          ? 'assets/icons/target_13.svg'
                          : 'assets/icons/users_12.svg',
                      iconSize: isGeo
                          ? const Size(13.3333, 13.3333)
                          : const Size(12, 12),
                      value: switch (rule) {
                        VotingRule.everyone => 'Everyone',
                        VotingRule.invitedOnly => 'Invited only',
                        VotingRule.locationAndTime => '$meters m Radial',
                      },
                      note: switch (rule) {
                        VotingRule.everyone =>
                          isPublic
                              ? 'Open to all guests'
                              : 'Everyone in the room',
                        VotingRule.invitedOnly => 'Only people you invite',
                        VotingRule.locationAndTime => 'Physical presence check',
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PolicyBox(
                      label: 'Visibility',
                      iconAsset: isPublic
                          ? 'assets/icons/globe_13.svg'
                          : 'assets/icons/lock_14.svg',
                      iconSize: isPublic
                          ? const Size(13, 13)
                          : const Size(11, 13),
                      value: isPublic ? 'Public' : 'Private',
                      note: isPublic
                          ? 'Anyone can find it'
                          : 'Only invited people can find it',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _Narrative(
              title: switch (rule) {
                VotingRule.everyone => 'Open Voting',
                VotingRule.invitedOnly => 'Invited Guests Only',
                VotingRule.locationAndTime => 'Perimeter Permissions Enforced',
              },
              text: isGeo
                  ? 'Only people inside $meters m of your position, during the time '
                        'window, can vote on upcoming tracks. Listeners outside this '
                        'area can still tune into the live broadcast.'
                  : (isPublic ? rule.description : privateRoomVotingText),
            ),
          ],
        ),
      ),
    );
  }
}

/// The tile, the two lines of the title, the line under them, and the green pill.
class _Title extends StatelessWidget {
  const _Title({required this.pill});

  final String pill;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfaceChip,
            borderRadius: BorderRadius.circular(8),
          ),
          child: SizedBox(
            width: 27.5,
            height: 32,
            child: Center(
              child: SvgPicture.asset(
                // The same ballot box as the heading of the voting rules, a little
                // smaller.
                'assets/icons/ballot_16.svg',
                width: 13.5,
                height: 14.607,
                colorFilter: const ColorFilter.mode(
                  AppColors.actionPrimary,
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Voting & Democratic Governance',
                // Inter SemiBold 14, a line of 20, tracking 0.14.
                style: AppText.body14SemiBold.copyWith(
                  height: 20 / 14,
                  letterSpacing: 0.14,
                ),
              ),
              Text(
                'Queue curation protocol',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                // Inter Regular 12, a line of 18, tracking 0.12, soft.
                style: AppText.body12.copyWith(
                  color: AppColors.textSoft,
                  letterSpacing: 0.12,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfaceSuccessDeep,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            child: Text(
              pill,
              maxLines: 1,
              // Inter Medium 12, a line of 16, tracking 0.24, soft green.
              style: AppText.body12Medium.copyWith(
                color: AppColors.textSuccessSoft,
                height: 16 / 12,
                letterSpacing: 0.24,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A small box with a label, a value with an icon, and a note.
class _PolicyBox extends StatelessWidget {
  const _PolicyBox({
    required this.label,
    required this.iconAsset,
    required this.iconSize,
    required this.value,
    required this.note,
  });

  final String label;
  final String iconAsset;
  final Size iconSize;
  final String value;
  final String note;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceChip,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              // Inter Medium 12, a line of 16, tracking 0.24, soft.
              style: AppText.body12Medium.copyWith(
                color: AppColors.textSoft,
                height: 16 / 12,
                letterSpacing: 0.24,
              ),
            ),
            const SizedBox(height: 3.5),
            Row(
              children: [
                SizedBox(
                  width: 13.3333,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: SvgPicture.asset(
                      iconAsset,
                      width: iconSize.width,
                      height: iconSize.height,
                      colorFilter: const ColorFilter.mode(
                        AppColors.actionPrimary,
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    // Inter SemiBold 14, a line of 20, tracking 0.14.
                    style: AppText.body14SemiBold.copyWith(
                      height: 20 / 14,
                      letterSpacing: 0.14,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3.5),
            Text(
              note,
              // Inter Regular 12, a line of 15, tracking 0.12, soft.
              style: AppText.body12.copyWith(
                color: AppColors.textSoft,
                height: 15 / 12,
                letterSpacing: 0.12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The dark box with a green shield, a short title and a text.
class _Narrative extends StatelessWidget {
  const _Narrative({required this.title, required this.text});

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.backgroundPage,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SvgPicture.asset(
                  'assets/icons/shield_check_13.svg',
                  width: 10.6667,
                  height: 13.3333,
                  colorFilter: const ColorFilter.mode(
                    AppColors.statusSuccess,
                    BlendMode.srcIn,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    // Inter Medium 12, a line of 16, tracking 0.24.
                    style: AppText.body12Medium.copyWith(
                      height: 16 / 12,
                      letterSpacing: 0.24,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              text,
              // Inter Regular 12, a line of 19.5, tracking 0.12, soft.
              style: AppText.body12.copyWith(
                color: AppColors.textSoft,
                height: 19.5 / 12,
                letterSpacing: 0.12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
