import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../shared/widgets/placeholder_page.dart';

/// The Profile tab. It is empty for now. The real page comes in Phase 2.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return PlaceholderPage(
      title: 'Profile',
      note: 'This page is empty for now. It is built in Phase 2.',
      // The way to Settings. `context.go` gives the page its own address.
      extra: TextButton(
        onPressed: () => context.go(AppRoutes.settings),
        child: const Text('Settings'),
      ),
    );
  }
}
