import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../data/my_profile_controller.dart';
import '../../data/plan.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/header_round_button.dart';
import '../../shared/widgets/premium_ring.dart';

class MyAvatar extends ConsumerWidget {
  const MyAvatar({super.key});

  static const double _ringWidth = 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(myProfileProvider).value;
    final url = profile?.avatarUrl;
    final premium = profile?.plan == Plan.premium;
    void open() => context.go(AppRoutes.profile);
    return Semantics(
      button: true,
      label: 'My profile',
      onTap: open,
      excludeSemantics: true,
      child: HeaderRoundButton(
        onTap: open,
        child: premium
            ? PremiumRing(
                width: _ringWidth,
                glow: false,
                child: AppAvatar(
                  size: HeaderRoundButton.size - 2 - 2 * _ringWidth,
                  image: url == null ? null : NetworkImage(url),
                ),
              )
            : AppAvatar(
                size: HeaderRoundButton.size - 2,
                image: url == null ? null : NetworkImage(url),
              ),
      ),
    );
  }
}
