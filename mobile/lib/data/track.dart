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

  /// Reads one song of `GET music/search/`. Gives `null` when it is not a song (no
  /// `track_id`). A title or an artist that is missing is *Untitled* and *Unknown
  /// artist*; an empty cover or an empty preview address (Deezer has no preview for
  /// some songs) is `null`; a length that is not a number, or is negative, is 0; a
  /// value of the wrong type is ignored.
  static Track? fromAnswer(Object? row) {
    if (row is! Map) return null;
    final rawId = row['track_id'];
    final id = (rawId is String ? rawId : (rawId is num ? '$rawId' : ''))
        .trim();
    if (id.isEmpty) return null;

    final title = _text(row['title']);
    final artist = _text(row['artist']);
    final cover = _text(row['album_art_url']);
    final preview = _text(row['preview_audio_url']);
    final length = row['duration_sec'];
    return Track(
      id: id,
      title: title.isEmpty ? 'Untitled' : title,
      artist: artist.isEmpty ? 'Unknown artist' : artist,
      album: _text(row['album']),
      artworkUrl: cover.isEmpty ? null : cover,
      durationSec: length is num && length > 0 ? length.toInt() : 0,
      previewUrl: preview.isEmpty ? null : preview,
    );
  }

  static String _text(Object? value) => value is String ? value.trim() : '';

  /// The second line of a row: `Daft Punk · Discovery`, or only the artist when
  /// the song has no album.
  String get artistAndAlbum => album.isEmpty ? artist : '$artist · $album';

  Track copyWith({
    String? id,
    String? title,
    String? artist,
    String? album,
    String? artworkUrl,
    int? durationSec,
    String? previewUrl,
  }) {
    return Track(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      artworkUrl: artworkUrl ?? this.artworkUrl,
      durationSec: durationSec ?? this.durationSec,
      previewUrl: previewUrl ?? this.previewUrl,
    );
  }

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
