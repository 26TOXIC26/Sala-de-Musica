import 'package:flutter/material.dart';

import '../../shared/widgets/placeholder_page.dart';

/// The Playlists tab. It is empty for now. The real page comes in Phase 5.
class PlaylistsPage extends StatelessWidget {
  const PlaylistsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderPage(
      title: 'Playlists',
      note: 'This page is empty for now. It is built in Phase 5.',
    );
  }
}
