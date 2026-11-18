import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import 'room_access_switch.dart';
import 'room_radius_box.dart';
import 'room_rule_card.dart';
import 'room_section_heading.dart';
import 'voting_rule.dart';

class VotingRulesSection extends StatelessWidget {
  const VotingRulesSection({
    super.key,
    required this.isPublic,
    required this.onPublicChanged,
    required this.rule,
    required this.onRuleChanged,
    required this.radiusMeters,
    required this.onRadiusChanged,
    required this.window,
  });

  final bool isPublic;
  final ValueChanged<bool> onPublicChanged;

  final VotingRule rule;
  final ValueChanged<VotingRule> onRuleChanged;

  final double radiusMeters;
  final ValueChanged<double> onRadiusChanged;

  final String window;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const RoomSectionHeading(
          iconAsset: 'assets/icons/ballot_16.svg',
          iconSize: Size(15, 16.23),
          title: 'Democratic Voting Rules',
          trailing: 'Core Architecture',
        ),
        const SizedBox(height: 16),
        RoomAccessSwitch(isPublic: isPublic, onChanged: onPublicChanged),
        const SizedBox(height: 16),
        if (!isPublic)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              privateRoomVotingText,
              style: AppText.body12.copyWith(
                color: AppColors.textSoft,
                letterSpacing: 0.12,
              ),
            ),
          )
        else
          for (var i = 0; i < VotingRule.values.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            RoomRuleCard(
              title: VotingRule.values[i].title,
              tag: VotingRule.values[i].tag,
              description: VotingRule.values[i].description,
              selected: VotingRule.values[i] == rule,
              onTap: () => onRuleChanged(VotingRule.values[i]),
              extra: VotingRule.values[i] == VotingRule.locationAndTime
                  ? RoomRadiusBox(
                      meters: radiusMeters,
                      window: window,
                      onChanged: onRadiusChanged,
                    )
                  : null,
            ),
          ],
      ],
    );
  }
}
