import '../../data/playlist.dart';

/// The tabs of the Library, in the order of Figma.
enum LibraryTab {
  yours('Your Playlists'),
  shared('Shared With You'),
  recent('Recently Edited'),
  public('Public Crates');

  const LibraryTab(this.label);

  /// The words on the tab.
  final String label;
}

/// How the Library sorts the playlists of the user into its sections (plan 5.8, table of
/// the Library). It is plain Dart with no widgets, so a test can try every case.
///
/// - **mine** are the playlists that the user made (`my_role` is OWNER);
/// - **shared** are the ones that somebody else made and the user is a member of (EDITOR or
///   VIEWER);
/// - the **library** is both: the user's own crates (a public playlist that the user only
///   sees is not in it);
/// - **recent** is the library, the most recently edited first (`updated_at`);
/// - **public** is every public playlist that the user can see;
/// - the **featured** playlist is the most recently edited one that the user can edit (the
///   big card *Recently Edited*).
///
/// Every list is sorted by `updated_at`, the newest first; playlists with the same time
/// (or no time) come in the order of their title, then their id, so the order never
/// changes between two loads.
class LibraryView {
  factory LibraryView(List<Playlist> all) {
    List<Playlist> sorted(Iterable<Playlist> list) => [...list]..sort(_newest);
    final library = sorted(all.where((playlist) => playlist.inLibrary));
    return LibraryView._(
      mine: sorted(all.where((playlist) => playlist.isMine)),
      shared: sorted(all.where((playlist) => playlist.isShared)),
      library: library,
      public: sorted(all.where((playlist) => playlist.isPublic)),
      featured: library.where((playlist) => playlist.canEdit).firstOrNull,
    );
  }

  const LibraryView._({
    required this.mine,
    required this.shared,
    required this.library,
    required this.public,
    required this.featured,
  });

  final List<Playlist> mine;
  final List<Playlist> shared;
  final List<Playlist> library;
  final List<Playlist> public;
  final Playlist? featured;

  /// The most recently edited first: the same list as [library].
  List<Playlist> get recent => library;

  /// The playlists of the user that the big card does not show already (the first tab shows
  /// the featured playlist once, in the card).
  List<Playlist> get mineWithoutFeatured => _without(mine);

  /// Same for the playlists that others shared.
  List<Playlist> get sharedWithoutFeatured => _without(shared);

  /// How many playlists are in the library, and how many of them have other people in
  /// them: *14 curated lists · 4 collaborative*.
  int get libraryCount => library.length;
  int get collaborativeCount =>
      library.where((playlist) => playlist.isCollaborative).length;

  List<Playlist> _without(List<Playlist> list) {
    final card = featured;
    return card == null
        ? list
        : [
            for (final playlist in list)
              if (playlist.id != card.id) playlist,
          ];
  }
}

int _newest(Playlist a, Playlist b) {
  final first = a.updatedAt;
  final second = b.updatedAt;
  if (first != null && second != null) {
    final byTime = second.compareTo(first);
    if (byTime != 0) return byTime;
  } else if (first != null) {
    return -1;
  } else if (second != null) {
    return 1;
  }
  final byTitle = a.title.toLowerCase().compareTo(b.title.toLowerCase());
  return byTitle != 0 ? byTitle : a.id.compareTo(b.id);
}
