/// A song, as `GET music/search/` gives it (Deezer, through our backend): the
/// numbers and texts that the app shows for a result, a queue row or the player.
class Track {
  const Track({
    required this.id,
    required this.title,
    required this.artist,
    this.album = '',
    this.artworkUrl,
    this.durationSec = 0,
    this.previewUrl,
  });

  /// The id of the song at Deezer (`track_id`), as a text.
  final String id;

  final String title;
  final String artist;

  /// The name of the album, or an empty text.
  final String album;

  /// The address of the cover, or `null` when there is none.
  final String? artworkUrl;

  /// The length of the whole song, in seconds.
  final int durationSec;

  /// The address of the 30 second preview, or `null` when Deezer has none.
  final String? previewUrl;

  /// The second line of a row: `Daft Punk · Discovery`, or only the artist when
  /// the song has no album.
  String get artistAndAlbum => album.isEmpty ? artist : '$artist · $album';

  @override
  bool operator ==(Object other) {
    return other is Track &&
        other.id == id &&
        other.title == title &&
        other.artist == artist &&
        other.album == album &&
        other.artworkUrl == artworkUrl &&
        other.durationSec == durationSec &&
        other.previewUrl == previewUrl;
  }

  // Two equal songs have the same id, so the id is enough for the hash.
  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Track($id, $title)';
}
