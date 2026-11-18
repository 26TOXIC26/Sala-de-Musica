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

  final String id;

  final String title;
  final String artist;

  final String album;

  final String? artworkUrl;

  final int durationSec;

  final String? previewUrl;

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

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Track($id, $title)';
}
