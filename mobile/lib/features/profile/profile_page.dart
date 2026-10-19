import 'package:flutter/material.dart';

import '../../shared/widgets/placeholder_page.dart';

/// The Profile tab. It is empty for now. The real page comes in Phase 2.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderPage(
      title: 'Profile',
      note: 'This page is empty for now. It is built in Phase 2.',
    );
  }
}
