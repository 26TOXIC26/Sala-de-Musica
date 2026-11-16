import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../shared/widgets/app_tappable.dart';

/// One voting rule of the Create Room form: a radio button, the name, a small word on
/// the right, and a line that says what the rule does. The rule that is chosen has
/// more under its text ([extra]: the box of the radius and the window).
///
/// Figma: `1:1253`, `1:1267` and `1:1281`, 350 wide, corners of 12, 14 inside. A rule
/// that is not chosen has the text-field color; the chosen one has the card color and
/// the shadow of a raised card. The radio button is 13 (4 under the top), then 12, then
/// the name (Inter SemiBold 14, a line of 20, tracking 0.14) with the word on the right
/// (Inter Medium 12, a line of 16, tracking 0.24, muted), and 2 under them the line
/// (Inter Regular 12, a line of 18, tracking 0.12, soft). The extra box is 12 under the
/// text and as wide as the card.
class RoomRuleCard extends StatelessWidget {
  const RoomRuleCard({
    super.key,
    required this.title,
    this.tag,
    required this.description,
    required this.selected,
    required this.onTap,
    this.extra,
  });

  /// The name of the rule.
  final String title;

  /// The small word on the right of the name, or `null`.
  final String? tag;

  /// What the rule does.
  final String description;

  /// Is this the rule that is chosen?
  final bool selected;

  /// A tap on the rule chooses it.
  final VoidCallback onTap;

  /// What shows under the text when the rule is chosen. It is not drawn when the rule
  /// is not chosen.
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: selected ? AppColors.surfaceCard : AppColors.surfaceTextField,
        borderRadius: BorderRadius.circular(12),
        boxShadow: selected ? AppShadows.floating : null,
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(
              title: title,
              tag: tag,
              description: description,
              selected: selected,
              onTap: onTap,
            ),
            if (selected && extra != null) ...[
              const SizedBox(height: 12),
              extra!,
            ],
          ],
        ),
      ),
    );
  }
}

/// The part that takes the tap: the radio button and the texts.
class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.tag,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String? tag;
  final String description;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      inMutuallyExclusiveGroup: true,
      checked: selected,
      label: [title, ?tag].join(', '),
      hint: description,
      onTap: onTap,
      excludeSemantics: true,
      // The hand of the mouse, the Tab key and Enter (or Space) choose the rule too.
      child: AppTappable(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: RoomRadio(selected: selected),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body14SemiBold.copyWith(
                            height: 20 / 14,
                            letterSpacing: 0.14,
                          ),
                        ),
                      ),
                      if (tag != null) ...[
                        const SizedBox(width: 8),
                        Text(
                          tag!,
                          maxLines: 1,
                          style: AppText.body12Medium.copyWith(
                            color: AppColors.textMuted,
                            height: 16 / 12,
                            letterSpacing: 0.24,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: AppText.body12.copyWith(
                      color: AppColors.textSoft,
                      letterSpacing: 0.12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A round radio button of 13: a white disc with a gray line; when it is on the line is
/// cyan and a cyan dot is in the middle (1.6 from the line). Figma draws the radio
/// buttons of the browser.
class RoomRadio extends StatelessWidget {
  const RoomRadio({super.key, required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 13,
      height: 13,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.radioFill,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? AppColors.actionPrimary : AppColors.radioLine,
          ),
        ),
        child: selected
            // The line is 1 and the dot is 1.6 inside it: 2.6 from the edge.
            ? const Padding(
                padding: EdgeInsets.all(2.6),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.actionPrimary,
                    shape: BoxShape.circle,
                  ),
                ),
              )
            : null,
      ),
    );
  }
}
