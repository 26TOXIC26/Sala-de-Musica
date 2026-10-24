import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/my_profile_controller.dart';
import '../../shared/widgets/app_avatar.dart';

/// The small round picture of the signed in user, for the top of a tab page (the
/// header of Profile, Events...), 32 pixels like in the header of Figma. It shows the
/// picture that the backend has; while the profile loads, or when there is no picture,
/// or when it cannot be loaded, it shows the person on a dark disc.
class MyAvatar extends ConsumerWidget {
  const MyAvatar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(myProfileProvider).value?.avatarUrl;
    return AppAvatar(size: 32, image: url == null ? null : NetworkImage(url));
  }
}
