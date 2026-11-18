import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_layout.dart';
import '../../core/api/api_exception.dart';
import '../../core/clock/clock.dart';
import '../../core/format/event_time_text.dart';
import '../../data/my_profile_controller.dart';
import '../../data/plan.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/frosted_top_bar.dart';
import 'create_room_draft.dart';
import 'create_room_draft_provider.dart';
import 'create_room_layout.dart';
import 'review_action_bar.dart';
import 'review_governance_card.dart';
import 'review_hero_card.dart';
import 'review_step_header.dart';
import 'review_window_card.dart';
import 'room_launcher.dart';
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
/// *Edit* goes back to the form (everything is kept). *Launch* sends the room (`POST
/// events/`, see [RoomLauncher]): while it is on its way both buttons wait and *Launch*
/// shows a spinner; if the backend says no, its sentence takes the place of the line
/// above the buttons, in the error color, and nothing is lost (press *Launch* again, or
/// *Edit*). When the room is made the form is cleared and the Events tab opens (the live
/// room page, 4.13, will open instead).
///
/// **Not drawn, because the backend has nothing for them:** the card *Sound Node Hardware
/// Anchor* (AirPlay, Sonos), the card *Expected Crowd*, the line *Promotion Mark*, the
/// line about the crossfade, the line about the *Crate Library*, and the chip *Master
/// Host*.
///
/// **A wide window** (bonus VI.1, see [CreateRoomLayout]): a tablet keeps the column of
/// the phone in the middle, and the bar at the bottom keeps its blur from edge to edge
/// with its sentence and buttons over the column. A big tablet or a computer shows the
/// header over two columns: the hero and, under it, the sentence and the buttons on the
/// left (where *Review Room* was on the form); the rules and the window on the right.
/// There the buttons are in the page: a bar over a low window would hide a third of it.
///
/// **A low window** (a phone held sideways, [AppLayout.isShort] and 600 or more wide)
/// keeps the buttons in a bar, so *Launch* is always at hand, but the bar has one row
/// ([ReviewActionBar.oneRow], 76 high), with two columns from 840 on like any wide window.
class CreateRoomReviewPage extends ConsumerStatefulWidget {
  const CreateRoomReviewPage({super.key});

  @override
  ConsumerState<CreateRoomReviewPage> createState() =>
      _CreateRoomReviewPageState();
}

class _CreateRoomReviewPageState extends ConsumerState<CreateRoomReviewPage> {
  /// The end of the page under a bar of one row: the bar and 16 of air, like the 136
  /// under the bar of 120 of a phone.
  static const double _oneRowBarPageEnd = ReviewActionBar.oneRowHeight + 16;

  /// Is the page already on its way back to the form?
  bool _leaving = false;

  /// Is the room on its way to the backend?
  bool _busy = false;

  /// The sentence of the last problem of *Launch*, or `null`.
  String? _problem;

  /// The draft that was sent. While the room is on its way the page shows this one:
  /// when the room is made the real draft is cleared, and the page must not turn into
  /// an empty review (or go back to the form) in the last frame before it closes.
  CreateRoomDraft? _sent;

  /// *Launch*: send the room. A second tap while it is on its way does nothing.
  Future<void> _launch(CreateRoomDraft draft) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _problem = null;
      _sent = draft;
    });
    try {
      final event = await ref.read(roomLauncherProvider).launch(draft);
      // The room is made. The page stays "busy" until it is gone. The Events tab
      // goes under the room, so the arrow of the room comes back to it.
      if (mounted) {
        context.go(AppRoutes.events);
        context.push(AppRoutes.eventRoomFor(event.id));
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _sent = null;
        _problem = ApiException.from(error).message;
      });
    }
  }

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
    final CreateRoomDraft draft = _sent ?? ref.watch(createRoomDraftProvider);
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
    final profile = ref.watch(myProfileProvider).value;
    final hostName = profile?.displayName ?? '';
    final isGeo = draft.effectiveRule == VotingRule.locationAndTime;

    const header = ReviewStepHeader(
      sentence:
          'Check the voting rules, the time and the place before '
          'going live.',
    );
    final hero = ReviewHeroCard(
      badge: draft.isPublic ? 'Public Room' : 'Private Room',
      perimeter: isGeo ? '${draft.radiusMeters.round()} m Perimeter' : null,
      eyebrow: '${weekdayText(draft.start)} Session',
      title: draft.title.trim(),
      hostName: hostName,
      // The host is the user: the picture they chose, or the one of their Google account.
      hostPicture: avatarImage(profile?.avatarUrl),
      hostPremium: profile?.plan == Plan.premium,
      description: draft.description,
    );
    final governance = ReviewGovernanceCard(
      rule: draft.effectiveRule,
      isPublic: draft.isPublic,
      radiusMeters: draft.radiusMeters,
    );
    final window = ReviewWindowCard(
      start: draft.start,
      end: draft.end,
      now: now,
    );
    final note =
        _problem ??
        (draft.isPublic
            ? 'Launching puts the room in Events for everyone.'
            : 'Launching opens a private room. You invite friends '
                  'next.');

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final size = WindowSize.forWidth(constraints.maxWidth);
          final columns = CreateRoomLayout.hasColumns(size);
          // A phone held sideways (the width of a phone upright stays as it is).
          final short =
              !size.isCompact && AppLayout.isShort(constraints.maxHeight);
          // A big tablet or a computer: the buttons under the hero (no bar over the
          // bottom of the page). A low window keeps its bar, with one row.
          final inlineActions = columns && !short;
          final maxWidth = CreateRoomLayout.maxWidthFor(size);
          // The bar at the bottom is 120 high; Figma leaves 136. A bar of one row is 76
          // high: 92. With the buttons in the page, the page ends like the form: 24.
          final double pageEnd = inlineActions
              ? 24
              : (short ? _oneRowBarPageEnd : 136);
          // On a wide window the side room of the page (and of a notch on a side).
          final side = maxWidth == null
              ? null
              : AppLayout.sideInset(
                  constraints.maxWidth - inset.horizontal,
                  maxWidth: maxWidth,
                );
          return Stack(
            children: [
              Positioned.fill(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    side == null ? 20 : inset.left + side,
                    64 + inset.top,
                    side == null ? 20 : inset.right + side,
                    pageEnd + inset.bottom,
                  ),
                  child: columns
                      // The header over the two columns, like the step line of the
                      // form; the buttons end the first column, where Review Room
                      // was on the form.
                      ? _blocks([
                          header,
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _blocks([
                                  hero,
                                  if (inlineActions)
                                    ReviewActions(
                                      note: note,
                                      noteIsError: _problem != null,
                                      noteCentered: false,
                                      isBusy: _busy,
                                      onEdit: _edit,
                                      onLaunch: () => _launch(draft),
                                    ),
                                ]),
                              ),
                              const SizedBox(width: CreateRoomLayout.columnGap),
                              Expanded(child: _blocks([governance, window])),
                            ],
                          ),
                        ])
                      : _blocks([header, hero, governance, window]),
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
                  contentMaxWidth: maxWidth,
                ),
              ),
              if (!inlineActions)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: ReviewActionBar(
                    note: note,
                    noteIsError: _problem != null,
                    isBusy: _busy,
                    onEdit: _edit,
                    onLaunch: () => _launch(draft),
                    contentMaxWidth: maxWidth,
                    oneRow: short,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  /// [blocks] one under the other, 32 apart (16 of margin and 16 of gap in Figma).
  Widget _blocks(List<Widget> blocks) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < blocks.length; i++) ...[
          if (i > 0) const SizedBox(height: 32),
          blocks[i],
        ],
      ],
    );
  }
}
