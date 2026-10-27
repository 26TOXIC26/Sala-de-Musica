import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import 'app_switch.dart';

/// A line with a title, a sentence under it, and a switch at the right end.
///
/// Figma: the *List row* (`17:52435`, `17:52448`): the words are 12 away from the switch;
/// the title is Inter Medium 14 (a line of 22) in the main text color, the sentence is
/// Inter Regular 12 (a line of 18) in the soft color, 4 under it. The whole row is the
/// button: a tap anywhere on it changes the switch.
///
/// A screen reader hears one switch with the title and the sentence, and whether it is on.
class SwitchRow extends StatelessWidget {
  const SwitchRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;

  /// `true`: the switch is on.
  final bool value;

  /// Called with the new value when the user taps the row. `null` makes the row do
  /// nothing (the switch is drawn the same).
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final change = onChanged;
    return Semantics(
      container: true,
      toggled: value,
      label: '$title. $subtitle',
      onTap: change == null ? null : () => change(!value),
      child: ExcludeSemantics(
        child: InkWell(
          onTap: change == null ? null : () => change(!value),
          borderRadius: BorderRadius.circular(8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  // As high as its words, also in a place that has a height.
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      // Inter Medium 14, a line of 22.
                      style: AppText.body14Medium.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: AppText.body12.copyWith(color: AppColors.textSoft),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              AppSwitch(value: value),
            ],
          ),
        ),
      ),
    );
  }
}
