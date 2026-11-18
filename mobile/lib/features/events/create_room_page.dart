import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_layout.dart';
import '../../core/clock/clock.dart';
import '../../core/format/event_time_text.dart';
import '../../core/location/location_service.dart';
import '../../shared/widgets/frosted_top_bar.dart';
import 'create_room_draft_provider.dart';
import 'create_room_footer.dart';
import 'create_room_layout.dart';
import 'create_room_step_bar.dart';
import 'room_identity_section.dart';
import 'room_time_picker.dart';
import 'time_and_place_section.dart';
import 'voting_rules_section.dart';

class CreateRoomPage extends ConsumerStatefulWidget {
  const CreateRoomPage({super.key});

  @override
  ConsumerState<CreateRoomPage> createState() => _CreateRoomPageState();
}

class _CreateRoomPageState extends ConsumerState<CreateRoomPage> {
  late final TextEditingController _title;
  late final TextEditingController _description;

  bool _showProblems = false;

  bool _timesEdited = false;

  bool _locating = false;

  String? _locationProblem;

  final _titleKey = GlobalKey();
  final _timeAndPlaceKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    final draft = ref.read(createRoomDraftProvider);
    _title = TextEditingController(text: draft.title);
    _description = TextEditingController(text: draft.description);
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  CreateRoomDraftNotifier get _draft =>
      ref.read(createRoomDraftProvider.notifier);

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.events);
    }
  }

  Future<void> _pickStart() async {
    final now = ref.read(clockProvider)();
    final picked = await pickRoomTime(
      context,
      initial: ref.read(createRoomDraftProvider).start,
      firstDay: now,
    );
    if (picked == null || !mounted) return;
    _draft.setStart(picked);
  }

  Future<void> _pickEnd() async {
    final start = ref.read(createRoomDraftProvider).start;
    final picked = await pickRoomTime(
      context,
      initial: ref.read(createRoomDraftProvider).end,
      firstDay: start,
    );
    if (picked == null || !mounted) return;
    _draft.setEnd(picked);
    setState(() => _timesEdited = true);
  }

  Future<void> _usePosition() async {
    if (_locating) return;
    setState(() {
      _locating = true;
      _locationProblem = null;
    });
    try {
      final position = await ref
          .read(locationServiceProvider)
          .currentPosition();
      if (!mounted) return;
      _draft.setPosition(position);
    } on LocationException catch (problem) {
      if (!mounted) return;
      setState(() => _locationProblem = problem.message);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _continue() {
    final problems = ref.read(createRoomDraftProvider).problems;
    if (problems.isEmpty) {
      context.push(AppRoutes.createRoomReview);
      return;
    }
    setState(() => _showProblems = true);
    final key = problems.title != null ? _titleKey : _timeAndPlaceKey;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = key.currentContext;
      if (target == null || !target.mounted) return;
      Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        alignment: 0.3,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context);
    final draft = ref.watch(createRoomDraftProvider);
    final now = ref.watch(clockProvider)();
    final problems = draft.problems;
    final position = draft.position;

    final identity = KeyedSubtree(
      key: _titleKey,
      child: RoomIdentitySection(
        titleController: _title,
        descriptionController: _description,
        titleProblem: _showProblems ? problems.title : null,
        onChanged: () {
          _draft.setTitle(_title.text);
          _draft.setDescription(_description.text);
        },
      ),
    );
    final timeAndPlace = TimeAndPlaceSection(
      key: _timeAndPlaceKey,
      start: draft.start,
      end: draft.end,
      now: now,
      onStartTap: _pickStart,
      onEndTap: _pickEnd,
      timeProblem: (_showProblems || _timesEdited) ? problems.time : null,
      hasPlace: position != null,
      placeTitle: position == null ? 'No place yet' : 'My position',
      placeSubtitle: position == null
          ? (draft.isPublic
                ? 'Add your position to keep the votes inside the venue.'
                : 'Optional. Add your position to give the room a place.')
          : '${position.latitude.toStringAsFixed(4)}, '
                '${position.longitude.toStringAsFixed(4)}',
      placeProblem: _locationProblem ?? (_showProblems ? problems.place : null),
      placeActionLabel: position == null ? 'Use my position' : 'Update',
      onPlaceAction: _usePosition,
      placeIsBusy: _locating,
    );
    final votingRules = VotingRulesSection(
      isPublic: draft.isPublic,
      onPublicChanged: _draft.setPublic,
      rule: draft.rule,
      onRuleChanged: _draft.setRule,
      radiusMeters: draft.radiusMeters,
      onRadiusChanged: _draft.setRadius,
      window:
          '${timeOfDayText(draft.start)} – '
          '${timeOfDayText(draft.end)}',
    );
    final footer = CreateRoomFooter(
      summary: draft.summary,
      isReady: problems.isEmpty,
      onPressed: _continue,
    );

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final size = WindowSize.forWidth(constraints.maxWidth);
          final maxWidth = CreateRoomLayout.maxWidthFor(size);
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
                    24 + inset.bottom,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const CreateRoomStepBar(),
                      const SizedBox(height: 24),
                      if (CreateRoomLayout.hasColumns(size))
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  identity,
                                  const SizedBox(height: 24),
                                  timeAndPlace,
                                ],
                              ),
                            ),
                            const SizedBox(width: CreateRoomLayout.columnGap),
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  votingRules,
                                  const SizedBox(height: 32),
                                  footer,
                                ],
                              ),
                            ),
                          ],
                        )
                      else ...[
                        identity,
                        const SizedBox(height: 24),
                        timeAndPlace,
                        const SizedBox(height: 24),
                        votingRules,
                        const SizedBox(height: 32),
                        footer,
                      ],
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
                  contentMaxWidth: maxWidth,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
