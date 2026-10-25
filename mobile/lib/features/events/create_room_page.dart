import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../shared/widgets/frosted_top_bar.dart';
import 'create_room_step_bar.dart';
import 'room_identity_section.dart';

/// The Create Room page, step 1 of 2 (`/events/create`): the user fills in the form of
/// a new event. This part has the title and the description; the time and the place,
/// and the voting rules, come in the next mini phases.
///
/// Figma: "Music Room — Create Room" (`1:1098`), 390 wide. The page scrolls **under**
/// the frosted top bar ([FrostedTopBar], 64 high): the content starts 64 down, with
/// 20 on the sides, the step line (34), then 24, then the first block.
///
/// It is not a tab (no bottom bar) and it comes up from the bottom. The arrow of the
/// top bar closes it: back to the page that opened it, or to the Events tab when the
/// page was opened by its address.
class CreateRoomPage extends StatefulWidget {
  const CreateRoomPage({super.key});

  @override
  State<CreateRoomPage> createState() => _CreateRoomPageState();
}

class _CreateRoomPageState extends State<CreateRoomPage> {
  final _title = TextEditingController();
  final _description = TextEditingController();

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
