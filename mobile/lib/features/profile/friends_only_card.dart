import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import 'profile_layer_card.dart';

class FriendsOnlyCard extends StatelessWidget {
  const FriendsOnlyCard({super.key, required this.bio, this.onOpenFriends});

  final String bio;

  final VoidCallback? onOpenFriends;

  @override
  Widget build(BuildContext context) {
    return ProfileLayerCard(
      icon: const LayerIcon(
        asset: 'assets/icons/users.svg',
        color: AppColors.textSuccessSoft,
        background: AppColors.surfaceSuccessDeep,
        size: Size(22.39, 28),
      ),
      title: 'Friends-Only Circle',
      subtitle: 'Shared with confirmed mutual connections',
      pill: const LayerPill(
        label: 'Friends Only',
        iconAsset: 'assets/icons/lock_small.svg',
        background: AppColors.surfaceSuccessDeep,
        foreground: AppColors.textSuccessSoft,
        shadow: true,
      ),
      children: [
        ProfileTextBox(bio, emptyText: 'Nothing shared with friends yet.'),
        if (onOpenFriends != null) _FriendsRow(onTap: onOpenFriends!),
      ],
    );
  }
}

class _FriendsRow extends StatelessWidget {
  const _FriendsRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: 'Friends. Your friends, requests and people to add.',
      excludeSemantics: true,
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surfaceTextField,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  SvgPicture.asset(
                    'assets/icons/users_20.svg',
                    width: 20,
                    height: 20,
                    colorFilter: const ColorFilter.mode(
                      AppColors.textSoft,
                      BlendMode.srcIn,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Friends',
                          style: AppText.body14SemiBold.copyWith(
                            height: 16 / 14,
                            letterSpacing: 0.28,
                          ),
                        ),
                        Text(
                          'Your friends, requests and people to add',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body12Medium.copyWith(
                            height: 16 / 12,
                            letterSpacing: 0.24,
                            color: AppColors.textSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  SvgPicture.asset(
                    'assets/icons/chevron_right.svg',
                    width: 18,
                    height: 18,
                    colorFilter: const ColorFilter.mode(
                      AppColors.textSoft,
                      BlendMode.srcIn,
                    ),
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
