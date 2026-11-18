import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/auth_controller.dart';
import '../../data/my_profile_controller.dart';
import '../../data/plan.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_top_bar.dart';

/// The round profile button for the right of a top bar ([AppTopBar]): **the picture of the signed in
/// user**, the one that the backend has (a photo that the user chose, or the picture of their Google
/// account), with the ring of the primary color for a Premium account. While the profile loads, or when
/// the user has no picture, it is the cyan circle with a person of the design ([TopBarProfileButton]).
///
/// It is the same picture as [MyAvatar] (the header of the tabs), for the pages that have the top bar of
/// the design: Create Room and its review, Now Playing, Settings, the friends, the other profiles, the
/// sheets of the playlists... A tap does what [onPressed] says (the Profile tab).
class MyProfileButton extends ConsumerWidget {
  const MyProfileButton({super.key, required this.onPressed});

  /// What happens on a tap.
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Only a signed in user has a profile: Settings can be open before the log in (to change the server), and
    // it must not ask the backend for a profile that nobody can read.
    final signedIn = ref.watch(
      authControllerProvider.select((session) => session.value != null),
    );
    final profile = signedIn ? ref.watch(myProfileProvider).value : null;
    return TopBarProfileButton(
      onPressed: onPressed,
      image: avatarImage(profile?.avatarUrl),
      premium: profile?.plan == Plan.premium,
    );
  }
}
