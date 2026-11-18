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

class CreateRoomReviewPage extends ConsumerStatefulWidget {
  const CreateRoomReviewPage({super.key});

  @override
  ConsumerState<CreateRoomReviewPage> createState() =>
      _CreateRoomReviewPageState();
}

class _CreateRoomReviewPageState extends ConsumerState<CreateRoomReviewPage> {
  static const double _oneRowBarPageEnd = ReviewActionBar.oneRowHeight + 16;

  bool _leaving = false;

  bool _busy = false;

  String? _problem;

  CreateRoomDraft? _sent;

  Future<void> _launch(CreateRoomDraft draft) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _problem = null;
      _sent = draft;
    });
    try {
      final event = await ref.read(roomLauncherProvider).launch(draft);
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

  void _edit() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.createRoom);
    }
  }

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
          final short =
              !size.isCompact && AppLayout.isShort(constraints.maxHeight);
          final inlineActions = columns && !short;
          final maxWidth = CreateRoomLayout.maxWidthFor(size);
          final double pageEnd = inlineActions
              ? 24
              : (short ? _oneRowBarPageEnd : 136);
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
