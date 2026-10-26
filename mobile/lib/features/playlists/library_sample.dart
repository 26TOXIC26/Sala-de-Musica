import 'package:flutter/widgets.dart';

/// A playlist of the grid *Your Playlists*, as the sample shows it.
class SamplePlaylist {
  const SamplePlaylist({
    required this.title,
    required this.subtitle,
    required this.metrics,
    required this.isPublic,
    required this.cover,
  });

  final String title;
  final String subtitle;
  final String metrics;
  final bool isPublic;
  final ImageProvider cover;
}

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

  /// *Your Playlists*: the link and the two cards.
  static const String viewAll = 'View all (10)';
  static const List<SamplePlaylist> yourPlaylists = [
    SamplePlaylist(
      title: 'Morning Pour Over',
      subtitle: 'Acoustic · Solo',
      metrics: '42 tracks · 2h 10m',
      isPublic: false,
      cover: AssetImage('assets/images/library_cover_1.jpg'),
    ),
    SamplePlaylist(
      title: 'Deep Focus & Minimal Synths',
      subtitle: 'Modular Ambient',
      metrics: '65 tracks · 3h 48m',
      isPublic: true,
      cover: AssetImage('assets/images/library_cover_2.jpg'),
    ),
  ];

  /// *Shared With You*: the count and the card.
  static const String sharedCount = '3 crates';
  static const String sharedTitle = 'Brooklyn Loft Crate';
  static const String sharedCurator = 'Julian K.';
  static const int sharedCollaborators = 3;
  static const String sharedMetrics = '54 tracks · 3h 12m';
  static const ImageProvider sharedThumbnail = AssetImage(
    'assets/images/library_shared_1.jpg',
  );
}
