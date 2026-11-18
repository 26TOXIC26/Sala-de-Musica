import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/auth_controller.dart';
import '../../data/my_profile_controller.dart';
import '../../data/plan.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_top_bar.dart';

class MyProfileButton extends ConsumerWidget {
  const MyProfileButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
