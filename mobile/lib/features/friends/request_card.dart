import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../data/person.dart';
import '../../shared/widgets/app_avatar.dart';

class RequestCard extends StatelessWidget {
  const RequestCard({
    super.key,
    required this.person,
    required this.subtitle,
    this.actions,
    this.onTap,
  });

  final Person person;

  final String subtitle;

  final Widget? actions;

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
                              Text(
                                person.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.body14SemiBold,
                              ),
                              const SizedBox(height: 2),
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
