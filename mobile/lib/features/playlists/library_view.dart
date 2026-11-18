import '../../data/playlist.dart';

enum LibraryTab {
  yours('Your Playlists'),
  shared('Shared With You'),
  recent('Recently Edited'),
  public('Public Crates');

  const LibraryTab(this.label);

  final String label;
}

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

  List<Playlist> get recent => library;

  List<Playlist> get mineWithoutFeatured => _without(mine);

  List<Playlist> get sharedWithoutFeatured => _without(shared);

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
