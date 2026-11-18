import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../data/my_profile_controller.dart';

void openProfile(BuildContext context, {required String userId, String? myId}) {
  if (userId == myId) {
    context.go(AppRoutes.profile);
  } else {
    context.push(AppRoutes.otherProfileOf(userId));
  }
}

class ProfileLink extends ConsumerWidget {
  const ProfileLink({
    super.key,
    required this.userId,
    required this.child,
    this.label,
  });

  final String? userId;

  final Widget child;

  final String? label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = userId;
    if (id == null || id.isEmpty) return child;
    final myId = ref.watch(
      myProfileProvider.select((profile) => profile.value?.id),
    );
    void open() => openProfile(context, userId: id, myId: myId);
    return MergeSemantics(
      child: Semantics(
        button: true,
        label: label,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: open,
            child: child,
          ),
        ),
      ),
    );
  }
}

TextStyle linkNameStyle(TextStyle base) {
  final weight = base.fontWeight;
  return base.copyWith(
    color: AppColors.accentCyan,
    fontWeight: weight != null && weight.value >= FontWeight.w500.value
        ? weight
        : FontWeight.w500,
  );
}
