import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../data/user_profile.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/status_pill.dart';

/// A person of the tab *Find people*: the picture, the name and the short bio,
/// and under them the first genres (left) and the action (right).
///
/// Figma: the List row of `17:49097`: 350 wide, the card color, corners of 12, 16
/// inside. The person (44 high), 12 under it a line of 32 or 26: the genres are
/// small chips (26 high, 5 apart) and the action is a button of 32 (*Add friend*)
/// or a pill of 26 (*Request sent*, *Friends*). So the card is 120 or 114 high.
class PersonCard extends StatelessWidget {
  const PersonCard({
    super.key,
    required this.profile,
    required this.action,
    this.onTap,
  });

  final UserProfile profile;

  /// What is on the right: a [SmallPillButton] or a pill.
  final Widget action;

  /// What happens when the user taps the card (it opens the profile of the
  /// person). The action keeps its own tap. `null`: the card does nothing.
  final VoidCallback? onTap;

  /// How many genres the card shows.
  static const genresShown = 2;

  @override
  Widget build(BuildContext context) {
    final person = profile.person;
    final url = person.avatarUrl;
    final genres = profile.genres.take(genresShown).toList();
    return Semantics(
      label: profile.publicBio.isEmpty
          ? person.name
          : '${person.name}, ${profile.publicBio}',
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
                              if (profile.publicBio.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                // Figma: Body/12/Regular with a line of 18, soft.
                                Text(
                                  profile.publicBio,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.body12.copyWith(
                                    color: AppColors.textSoft,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: ExcludeSemantics(
                          child: Row(
                            children: [
                              for (
                                var index = 0;
                                index < genres.length;
                                index++
                              )
                                Flexible(
                                  child: Padding(
                                    padding: EdgeInsets.only(
                                      right: index == genres.length - 1 ? 0 : 5,
                                    ),
                                    child: StatusPill(
                                      text: genres[index],
                                      background: AppColors.surfaceChip,
                                      color: AppColors.textSoft,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Its own stop for a screen reader: with a single button the
                      // label of the card would be merged into the button.
                      Semantics(container: true, child: action),
                    ],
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
