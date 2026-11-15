import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../data/events_controller.dart';
import '../../data/friends_controller.dart';
import 'notifications_sheet.dart';

/// The round button of 32 pixels with the notification bell icon and pending badge.
///
/// Tapping it opens the [NotificationsSheet] showing pending friend requests and
/// room invitations.
class NotificationBellButton extends ConsumerWidget {
  const NotificationBellButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final friendsAsync = ref.watch(friendsProvider);
    final eventsAsync = ref.watch(eventsProvider);

    final requests = friendsAsync.value?.received.length ?? 0;
    final invitations = eventsAsync.value?.pendingInvitations.length ?? 0;
    final count = requests + invitations;

    return Semantics(
      button: true,
      label: count > 0 ? 'Notifications, $count new' : 'Notifications',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: () => showNotificationsSheet(context),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.surfaceCard,
                  shape: BoxShape.circle,
                  boxShadow: AppShadows.subtle,
                ),
                child: SizedBox(
                  width: 32,
                  height: 32,
                  child: Center(
                    child: SvgPicture.asset(
                      'assets/icons/bell_16.svg',
                      width: 16,
                      height: 16,
                      colorFilter: const ColorFilter.mode(
                        AppColors.textPrimary,
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
                ),
              ),
              if (count > 0)
                Positioned(
                  top: -2,
                  right: -2,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.accentCyan,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.backgroundPage,
                        width: 1.5,
                      ),
                    ),
                    child: SizedBox(
                      width: 14,
                      height: 14,
                      child: Center(
                        child: Text(
                          count > 9 ? '9+' : '$count',
                          style: AppText.body10.copyWith(
                            color: AppColors.textOnPrimary,
                            fontWeight: FontWeight.bold,
                            height: 1,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
