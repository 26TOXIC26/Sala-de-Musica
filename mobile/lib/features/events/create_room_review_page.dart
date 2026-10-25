import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../shared/widgets/placeholder_page.dart';
import '../../shared/widgets/secondary_button.dart';

/// Step 2 of 2 of Create Room (`/events/create/review`): for now only a placeholder,
/// until mini phase 4.11 draws the review. *Edit* goes back to step 1: what the user
/// typed is kept (see `createRoomDraftProvider`).
class CreateRoomReviewPage extends StatelessWidget {
  const CreateRoomReviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PlaceholderPage(
        title: 'Review',
        note: 'The review of your room comes in the next step.',
        extra: SecondaryButton(
          label: 'Edit',
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.createRoom);
            }
          },
        ),
      ),
    );
  }
}
