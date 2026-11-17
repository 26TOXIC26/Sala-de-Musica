import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import 'room_access_switch.dart';
import 'room_radius_box.dart';
import 'room_rule_card.dart';
import 'room_section_heading.dart';
import 'voting_rule.dart';

/// The third block of the Create Room form: the heading *Democratic Voting Rules*, the
/// switch *Public* / *Private*, and the three rules, one under the other.
///
/// **A private room has no rules to choose** (only the invited people can find it, and
/// every one of them votes, with no exception): the three rules are not drawn, and one
/// sentence says so ([privateRoomVotingText]). The rule that was chosen stays in the draft, so it
/// is back when the room is public again.
///
/// Figma: `1:1227`. The heading is 24 high with the small cyan word *Core Architecture*
/// on the right; 16 under it the switch (48 high); 16 under it the rules, 10 apart. The
/// rule *Location + Time Restricted*, when it is chosen, shows the box of the radius and
/// the window ([RoomRadiusBox]) under its text.
///
/// **Not drawn:** the pill *IoT Active* and the lightning of the third rule, and the
/// sentence about hardware (the backend has no IoT: the rule says what the backend does).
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

  /// `true`: the room is public. `false`: it is private (for the invited).
  final bool isPublic;
  final ValueChanged<bool> onPublicChanged;

  /// The rule that is chosen.
  final VotingRule rule;
  final ValueChanged<VotingRule> onRuleChanged;

  /// The radius of the rule *Location + Time Restricted*, in meters.
  final double radiusMeters;
  final ValueChanged<double> onRadiusChanged;

  /// The window of time, already written (`8:00 PM – 1:00 AM`).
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
