import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../core/clock/clock.dart';
import '../../shared/widgets/frosted_top_bar.dart';
import 'create_room_step_bar.dart';
import 'room_identity_section.dart';
import '../../core/format/event_time_text.dart';
import 'time_and_place_section.dart';
import 'voting_rule.dart';
import 'voting_rules_section.dart';

/// The Create Room page, step 1 of 2 (`/events/create`): the user fills in the form of
/// a new event. It has the title and the description, the time and the place, and the
/// voting rules; the buttons at the bottom and the checks come in the next mini phases.
///
/// Figma: "Music Room — Create Room" (`1:1098`), 390 wide. The page scrolls **under**
/// the frosted top bar ([FrostedTopBar], 64 high): the content starts 64 down, with
/// 20 on the sides, the step line (34), then 24, then the first block.
///
/// It is not a tab (no bottom bar) and it comes up from the bottom. The arrow of the
/// top bar closes it: back to the page that opened it, or to the Events tab when the
/// page was opened by its address.
class CreateRoomPage extends ConsumerStatefulWidget {
  const CreateRoomPage({super.key});

  @override
  ConsumerState<CreateRoomPage> createState() => _CreateRoomPageState();
}

class _CreateRoomPageState extends ConsumerState<CreateRoomPage> {
  final _title = TextEditingController();
  final _description = TextEditingController();

  /// When the event starts: the next full hour. And when it closes: 5 hours later (the
  /// evening of Figma, 8 PM to 1 AM). The user changes them in mini phase 4.10.
  late final DateTime _start;
  late final DateTime _end;

  /// The room is public (anybody can find it) or private (only the invited).
  bool _isPublic = true;

  /// Who can vote. *Everyone in Room* at the start: the other two need more (an
  /// invitation, a place), which the user chooses on purpose.
  VotingRule _rule = VotingRule.everyone;

  /// The radius of the rule *Location + Time Restricted*: 50 meters like Figma.
  double _radius = 50;

  @override
  void initState() {
    super.initState();
    final now = ref.read(clockProvider)();
    _start = DateTime(now.year, now.month, now.day, now.hour + 1);
    _end = _start.add(const Duration(hours: 5));
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.events);
    }
  }

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context);
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: SingleChildScrollView(
              // 64 for the top bar (and the notch), then the page. 24 at the end
              // (and the home bar of the phone).
              padding: EdgeInsets.fromLTRB(
                20,
                64 + inset.top,
                20,
                24 + inset.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const CreateRoomStepBar(),
                  const SizedBox(height: 24),
                  RoomIdentitySection(
                    titleController: _title,
                    descriptionController: _description,
                  ),
                  const SizedBox(height: 24),
                  TimeAndPlaceSection(
                    start: _start,
                    end: _end,
                    now: ref.watch(clockProvider)(),
                    // No place yet: the user adds one in mini phase 4.10.
                    hasPlace: false,
                    placeTitle: 'No place yet',
                    placeSubtitle:
                        'Add your position to keep the votes inside the venue.',
                  ),
                  const SizedBox(height: 24),
                  VotingRulesSection(
                    isPublic: _isPublic,
                    onPublicChanged: (value) =>
                        setState(() => _isPublic = value),
                    rule: _rule,
                    onRuleChanged: (value) => setState(() => _rule = value),
                    radiusMeters: _radius,
                    onRadiusChanged: (value) => setState(() => _radius = value),
                    window: '${timeOfDayText(_start)} – ${timeOfDayText(_end)}',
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
        ],
      ),
    );
  }
}
