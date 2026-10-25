import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../core/clock/clock.dart';
import '../../core/format/event_time_text.dart';
import '../../data/my_profile_controller.dart';
import '../../shared/widgets/frosted_top_bar.dart';
import 'create_room_draft_provider.dart';
import 'review_action_bar.dart';
import 'review_governance_card.dart';
import 'review_hero_card.dart';
import 'review_step_header.dart';
import 'review_window_card.dart';
import 'voting_rule.dart';

/// Step 2 of 2 of Create Room (`/events/create/review`): the user checks what they
/// filled in on the form, then goes back with *Edit* or goes on with *Launch*.
///
/// Figma: "Music Room — Create Room Review" (`1:286`), 390 wide. Like the form it scrolls
/// **under** the frosted top bar (64 high) and the bar at the bottom: the content starts
/// 64 down, with 20 on the sides, the blocks are 32 apart (16 of margin and 16 of gap), and
/// the page ends with 136 (the bar at the bottom is 120 high).
///
/// The page shows [createRoomDraftProvider]: nothing is typed here. If the draft has a
/// problem (the user opened the address by hand, or the app was closed and opened
/// again), the page goes back to the form, where the sentences say what is missing.
///
/// *Edit* goes back to the form (everything is kept). *Launch* does nothing yet: mini
/// phase 4.12 sends the room to the backend.
///
/// **Not drawn, because the backend has nothing for them:** the card *Sound Node Hardware
/// Anchor* (AirPlay, Sonos), the card *Expected Crowd*, the line *Promotion Mark*, the
/// line about the crossfade, the line about the *Crate Library*, and the chip *Master
/// Host*.
class CreateRoomReviewPage extends ConsumerStatefulWidget {
  const CreateRoomReviewPage({super.key});

  @override
  ConsumerState<CreateRoomReviewPage> createState() =>
      _CreateRoomReviewPageState();
}

class _CreateRoomReviewPageState extends ConsumerState<CreateRoomReviewPage> {
  /// Is the page already on its way back to the form?
  bool _leaving = false;

  /// Back to the form.
  void _edit() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.createRoom);
    }
  }

  /// The arrow of the top bar leaves the whole Create Room flow: the review and the form.
  void _close() {
    final router = GoRouter.of(context);
    if (!router.canPop()) {
      router.go(AppRoutes.events);
      return;
    }
    router.pop();
    if (router.canPop()) {
      router.pop();
    } else {
      router.go(AppRoutes.events);
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(createRoomDraftProvider);
    if (!draft.problems.isEmpty) {
      if (!_leaving) {
        _leaving = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) context.go(AppRoutes.createRoom);
        });
      }
      return const Scaffold();
    }

    final inset = MediaQuery.paddingOf(context);
    final now = ref.watch(clockProvider)();
    final hostName = ref.watch(myProfileProvider).value?.displayName ?? '';
    final isGeo = draft.rule == VotingRule.locationAndTime;

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                20,
                64 + inset.top,
                20,
                // The bar at the bottom is 120 high; Figma leaves 136.
                136 + inset.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const ReviewStepHeader(
                    sentence:
                        'Check the voting rules, the time and the place before '
                        'going live.',
                  ),
                  const SizedBox(height: 32),
                  ReviewHeroCard(
                    badge: draft.isPublic ? 'Public Room' : 'Private Room',
                    perimeter: isGeo
                        ? '${draft.radiusMeters.round()} m Perimeter'
                        : null,
                    eyebrow: '${weekdayText(draft.start)} Session',
                    title: draft.title.trim(),
                    hostName: hostName,
                    description: draft.description,
                  ),
                  const SizedBox(height: 32),
                  ReviewGovernanceCard(
                    rule: draft.rule,
                    isPublic: draft.isPublic,
                    radiusMeters: draft.radiusMeters,
                  ),
                  const SizedBox(height: 32),
                  ReviewWindowCard(
                    start: draft.start,
                    end: draft.end,
                    now: now,
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: FrostedTopBar(
              title: 'Create Room',
              onClose: _close,
              onProfile: () => context.go(AppRoutes.profile),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: ReviewActionBar(
              note: draft.isPublic
                  ? 'Launching puts the room in Events for everyone.'
                  : 'Launching opens a private room. You invite friends next.',
              onEdit: _edit,
            ),
          ),
        ],
      ),
    );
  }
}
