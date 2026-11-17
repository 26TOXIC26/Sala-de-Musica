import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../data/my_profile_controller.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/header_round_button.dart';

/// The small round picture of the signed in user, for the top of a tab page (the
/// header of Profile, Events...), a [HeaderRoundButton] of 36 pixels. It shows the
/// picture that the backend has; while the profile loads, or when there is no picture,
/// or when it cannot be loaded, it shows the person on a dark disc.
///
/// **A tap on it opens the Profile tab** (mini phase 8.4), from any page that has it:
/// the tabs, the live room, the devices page. It works while the profile loads and when it
/// failed to load (the Profile tab then shows *Try again*), because the user always has
/// a profile page to go to. For a screen reader it is the button *My profile*.
class MyAvatar extends ConsumerWidget {
  const MyAvatar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(myProfileProvider).value?.avatarUrl;
    void open() => context.go(AppRoutes.profile);
    // The picture alone says nothing to a screen reader (not even "image"): the
    // button says *My profile*.
    return Semantics(
      button: true,
      label: 'My profile',
      onTap: open,
      excludeSemantics: true,
      // The hand of the mouse, the Tab and Enter keys of a computer, and the soft answer
      // of the button. The picture fills the round, inside its thin line.
      child: HeaderRoundButton(
        onTap: open,
        child: AppAvatar(
          size: HeaderRoundButton.size - 2,
          image: url == null ? null : NetworkImage(url),
        ),
      ),
    );
  }
}
