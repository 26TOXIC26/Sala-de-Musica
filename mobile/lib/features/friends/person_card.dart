import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../data/user_profile.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/status_pill.dart';

class PersonCard extends StatelessWidget {
  const PersonCard({
    super.key,
    required this.profile,
    required this.action,
    this.onTap,
  });

  final UserProfile profile;

  final Widget action;

  final VoidCallback? onTap;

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
                              Text(
                                person.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.body14SemiBold,
                              ),
                              if (profile.publicBio.isNotEmpty) ...[
                                const SizedBox(height: 2),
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
