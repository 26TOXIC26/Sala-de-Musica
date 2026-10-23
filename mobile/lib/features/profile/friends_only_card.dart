import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import 'profile_layer_card.dart';

/// The *Friends-Only Circle* card of the Profile page: what only the accepted
/// friends can see (the second of the 3 layers of the subject).
///
/// Figma: "Section - LEVEL 2: Friends-Only Information" (`1:1681`), 350 wide: a
/// title with a green icon and the green pill *Friends Only*. Under it Figma has
/// a list of recent rooms and the switch *Nearby Proximity Radar*: the backend
/// has no data for them, so the app puts the text of the layer (`friends_only_bio`)
/// in the dark box instead, like the bio of the public card, and does not draw
/// the switch.
///
/// Under the text the card has a row *Friends* that opens the Friends page (the
/// place of the switch of Figma). Figma has no way in to that page, so the row is
/// the choice of the app.
class FriendsOnlyCard extends StatelessWidget {
  const FriendsOnlyCard({super.key, required this.bio, this.onOpenFriends});

  /// The text that only the friends of the person can read.
  final String bio;

  /// What the row *Friends* does. `null` hides the row.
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

/// The row *Friends*: a small icon, the name of the row, a line that says what is
/// behind it, and an arrow. It looks like the row *Account Security Email* of the
/// Private Vault card (the same dark box), and all of it is the button.
class _FriendsRow extends StatelessWidget {
  const _FriendsRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      // The row is one stop for a screen reader, not a part of the card.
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
                        // The same two lines as the row of the Private Vault.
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
