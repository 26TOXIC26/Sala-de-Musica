import 'package:flutter/widgets.dart';

/// What the Library shows **for now** (mini phases 5.4 and 5.5, the look): the words and
/// the numbers of the Figma frame `1:2093`. The real playlists come in 5.6, and this file
/// goes away then (the tests keep their own copy).
class LibrarySample {
  const LibrarySample._();

  static const String title = 'Crate Library';
  static const String subtitle = '14 curated lists · 4 collaborative';

  /// The tabs, as in Figma.
  static const List<String> tabs = [
    'Your Playlists',
    'Shared With You',
    'Recently Edited',
    'Public Crates',
  ];

  /// The big card.
  static const String recentTitle = 'Late Night Synthesis';
  static const String recentSubtitle = 'Collaborative crate · 5 members';
  static const String recentTracks = '28 tracks';
  static const String recentDuration = '1 hr 42 min';
  static const String recentEdited = 'Edited 2m ago';

  /// The 4 pictures of its collage.
  static const List<ImageProvider> recentCovers = [
    AssetImage('assets/images/library_collage_1.jpg'),
    AssetImage('assets/images/library_collage_2.jpg'),
    AssetImage('assets/images/library_collage_3.jpg'),
    AssetImage('assets/images/library_collage_4.jpg'),
  ];
}
