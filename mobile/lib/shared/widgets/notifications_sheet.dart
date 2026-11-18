import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../data/event_room.dart';
import '../../data/events_controller.dart';
import '../../data/events_repository.dart';
import '../../data/friends_controller.dart';
import '../../data/friendship.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/secondary_button.dart';

/// Shows the notifications bottom sheet.
///
/// Like the other sheets (`showAppBottomSheet`) it opens over the whole window: on a
/// phone over the bottom bar, on a wide window over the side bar too (the dimmed
/// layer covers everything, and the sheet stands in the middle of the window). A big
/// tablet or a computer shows it as a window in the middle of the screen
/// ([SheetLook.dialog]).
void showNotificationsSheet(BuildContext context) {
  if (SheetLook.forWindow(MediaQuery.sizeOf(context)) == SheetLook.dialog) {
    showDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierColor: AppColors.overlayDimmed,
      builder: (context) => const AppSheetDialog(child: NotificationsSheet()),
    );
    return;
  }
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: AppColors.surfaceCard,
    builder: (context) => const NotificationsSheet(),
  );
}

/// The notifications bottom sheet: incoming friend requests and room invitations.
class NotificationsSheet extends ConsumerStatefulWidget {
  const NotificationsSheet({super.key});

  @override
  ConsumerState<NotificationsSheet> createState() => _NotificationsSheetState();
}

class _NotificationsSheetState extends ConsumerState<NotificationsSheet> {
  final Set<String> _busyRequests = {};

  Future<void> _handleAnswer(Friendship request, {required bool accept}) async {
    if (_busyRequests.contains(request.id)) return;
    setState(() => _busyRequests.add(request.id));

    final messenger = ScaffoldMessenger.of(context);
    final notifier = ref.read(friendsProvider.notifier);

    try {
      if (accept) {
        await notifier.accept(request);
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              '${request.person.name} is now your friend!',
              style: AppText.body14,
            ),
          ),
        );
      } else {
        await notifier.reject(request);
      }
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Could not update request. Please try again.',
            style: AppText.body14,
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _busyRequests.remove(request.id));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final friendsAsync = ref.watch(friendsProvider);
    final eventsAsync = ref.watch(eventsProvider);

    final requests = friendsAsync.value?.received ?? const <Friendship>[];
    final invitations =
        eventsAsync.value?.pendingInvitations ?? const <EventRoom>[];
    final totalCount = requests.length + invitations.length;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom + 16,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header row
              Row(
                children: [
                  Text('Notifications', style: AppText.title18),
                  if (totalCount > 0) ...[
                    const SizedBox(width: 8),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.surfaceTealTint,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        child: Text(
                          '$totalCount new',
                          style: AppText.body10.copyWith(
                            color: AppColors.accentCyan,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                  const Spacer(),
                  Semantics(
                    button: true,
                    label: 'Close notifications',
                    child: MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: AppColors.surfaceChip,
                            shape: BoxShape.circle,
                            boxShadow: AppShadows.subtle,
                          ),
                          child: SizedBox(
                            width: 32,
                            height: 32,
                            child: Center(
                              child: SvgPicture.asset(
                                'assets/icons/x.svg',
                                width: 14,
                                height: 14,
                                colorFilter: const ColorFilter.mode(
                                  AppColors.textSoft,
                                  BlendMode.srcIn,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Empty state
              if (totalCount == 0) ...[
                const SizedBox(height: 16),
                Center(
                  child: SvgPicture.asset(
                    'assets/icons/circle_check.svg',
                    width: 40,
                    height: 40,
                    colorFilter: const ColorFilter.mode(
                      AppColors.statusSuccess,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: Text(
                    'All caught up!',
                    style: AppText.title16.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Center(
                  child: Text(
                    'You have no pending friend requests or room invitations.',
                    textAlign: TextAlign.center,
                    style: AppText.body12.copyWith(color: AppColors.textSoft),
                  ),
                ),
                const SizedBox(height: 24),
              ],

              // Friend requests section
              if (requests.isNotEmpty) ...[
                Text(
                  'FRIEND REQUESTS (${requests.length})',
                  style: AppText.label.copyWith(
                    color: AppColors.accentCyan,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 8),
                for (final req in requests) ...[
                  _FriendRequestCard(
                    request: req,
                    isBusy: _busyRequests.contains(req.id),
                    onAccept: () => _handleAnswer(req, accept: true),
                    onReject: () => _handleAnswer(req, accept: false),
                  ),
                  const SizedBox(height: 8),
                ],
                const SizedBox(height: 16),
              ],

              // Room invitations section
              if (invitations.isNotEmpty) ...[
                Text(
                  'ROOM INVITATIONS (${invitations.length})',
                  style: AppText.label.copyWith(
                    color: AppColors.accentCyan,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 8),
                for (final inv in invitations) ...[
                  _InvitationCard(
                    invitation: inv,
                    onTapRoom: () {
                      Navigator.of(context).pop();
                      context.push(AppRoutes.eventRoomFor(inv.id));
                    },
                    onAccept: () {
                      ref.read(eventsProvider.notifier).accept(inv.id);
                      Navigator.of(context).pop();
                      context.push(AppRoutes.eventRoomFor(inv.id));
                    },
                    onDecline: () {
                      ref.read(eventsProvider.notifier).decline(inv.id);
                      ref
                          .read(eventsRepositoryProvider)
                          .declineInvite(inv.id)
                          .catchError((_) {});
                    },
                  ),
                  const SizedBox(height: 8),
                ],
                const SizedBox(height: 16),
              ],

              // Direct link to Friends page
              SecondaryButton(
                kind: SecondaryButtonKind.chip,
                label: 'View all friends & requests',
                iconAsset: 'assets/icons/users.svg',
                onPressed: () {
                  Navigator.of(context).pop();
                  context.push(AppRoutes.friends);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FriendRequestCard extends StatelessWidget {
  const _FriendRequestCard({
    required this.request,
    required this.isBusy,
    required this.onAccept,
    required this.onReject,
  });

  final Friendship request;
  final bool isBusy;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final person = request.person;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceChip,
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppShadows.subtle,
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            AppAvatar(
              size: 40,
              image: avatarImage(person.avatarUrl),
              premium: person.premium,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    person.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body14SemiBold,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Wants to connect',
                    style: AppText.body12.copyWith(color: AppColors.textSoft),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (isBusy)
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.accentCyan,
                ),
              )
            else ...[
              SecondaryButton(
                kind: SecondaryButtonKind.outline,
                label: 'Accept',
                onPressed: onAccept,
              ),
              const SizedBox(width: 6),
              SecondaryButton(
                kind: SecondaryButtonKind.chip,
                label: 'Decline',
                onPressed: onReject,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InvitationCard extends StatelessWidget {
  const _InvitationCard({
    required this.invitation,
    required this.onTapRoom,
    required this.onAccept,
    required this.onDecline,
  });

  final EventRoom invitation;
  final VoidCallback onTapRoom;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceChip,
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppShadows.subtle,
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onTapRoom,
                  child: Row(
                    children: [
                      DecoratedBox(
                        decoration: const BoxDecoration(
                          color: AppColors.surfaceCard,
                          shape: BoxShape.circle,
                        ),
                        child: SizedBox(
                          width: 40,
                          height: 40,
                          child: Center(
                            child: SvgPicture.asset(
                              'assets/icons/broadcast_15.svg',
                              width: 18,
                              height: 18,
                              colorFilter: const ColorFilter.mode(
                                AppColors.accentCyan,
                                BlendMode.srcIn,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              invitation.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.body14SemiBold,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Hosted by ${invitation.creatorName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.body12.copyWith(
                                color: AppColors.textSoft,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SecondaryButton(
              kind: SecondaryButtonKind.outline,
              label: 'Accept',
              onPressed: onAccept,
            ),
            const SizedBox(width: 6),
            SecondaryButton(
              kind: SecondaryButtonKind.chip,
              label: 'Decline',
              onPressed: onDecline,
            ),
          ],
        ),
      ),
    );
  }
}
