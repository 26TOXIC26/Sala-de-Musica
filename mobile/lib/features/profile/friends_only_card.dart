import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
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
class FriendsOnlyCard extends StatelessWidget {
  const FriendsOnlyCard({super.key, required this.bio});

  /// The text that only the friends of the person can read.
  final String bio;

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
      ],
    );
  }
}
