import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../data/person.dart';
import '../../shared/widgets/app_avatar.dart';

/// A request of the Requests and Sent tabs: the picture and the name of the
/// person with a small line under it (*2h ago*), and under them the buttons when
/// there are some (*Accept* and *Reject*).
///
/// Figma: the List row of `17:49050`: 350 wide, the card color, corners of 12, 16
/// inside; the person (44 high) and, 16 under it, the buttons (32 high, 8 apart).
/// Without [actions] the card is only the person (76 high). With [onTap] a tap on
/// the card opens the profile of the person.
class RequestCard extends StatelessWidget {
  const RequestCard({
    super.key,
    required this.person,
    required this.subtitle,
    this.actions,
    this.onTap,
  });

  final Person person;

  /// The small line under the name (*2h ago*).
  final String subtitle;

  /// The buttons, or `null` for none.
  final Widget? actions;

  /// What happens when the user taps the card (it opens the profile of the
  /// person). The buttons keep their own taps. `null`: the card does nothing.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final url = person.avatarUrl;
    return Semantics(
      label: '${person.name}, $subtitle',
      button: onTap != null,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ExcludeSemantics(
                    child: Row(
                      children: [
                        AppAvatar(
                          size: 44,
                          image: url == null ? null : NetworkImage(url),
                          premium: person.premium,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Figma: Body/14/Semi Bold with a line of 22.
                              Text(
                                person.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.body14SemiBold,
                              ),
                              const SizedBox(height: 2),
                              // Figma: Body/12/Regular with a line of 18, soft.
                              Text(
                                subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.body12.copyWith(
                                  color: AppColors.textSoft,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (actions != null) ...[
                    const SizedBox(height: 16),
                    actions!,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
