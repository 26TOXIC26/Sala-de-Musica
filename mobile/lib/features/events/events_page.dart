import 'package:flutter/material.dart';

import '../../shared/widgets/placeholder_page.dart';

/// The Events tab. It is empty for now. The real page comes in Phase 4.
class EventsPage extends StatelessWidget {
  const EventsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderPage(
      title: 'Events',
      note: 'This page is empty for now. It is built in Phase 4.',
    );
  }
}
