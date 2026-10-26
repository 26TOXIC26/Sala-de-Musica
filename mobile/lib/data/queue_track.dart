import 'track.dart';

/// One song of the queue of an event, as `GET events/{id}/queue/` gives it.
///
/// The backend gives the queue already ranked (the highest score first). The score is
/// the sum of the votes; [myVote] is what the user voted: 1 (up), -1 (down) or 0 (no
/// vote).
class QueueTrack {
  const QueueTrack({
    required this.id,
    required this.trackId,
    required this.title,
    required this.artist,
    this.artworkUrl,
    this.durationSec = 0,
    this.previewUrl,
    this.score = 0,
    this.addedBy = '',
    this.addedAt,
    this.myVote = 0,
  });

  /// The id of the row of the queue (the one that the vote address needs).
  final String id;

  /// The id of the song at Deezer.
  final String trackId;

  final String title;
  final String artist;

  /// The address of the cover, or `null` when there is none.
  final String? artworkUrl;

  /// The length of the whole song, in seconds.
  final int durationSec;

  /// The address of the 30 second preview, or `null` when Deezer has none.
  final String? previewUrl;

  /// The score of the song (it can be negative).
  final int score;

  /// The id of the user who suggested it.
  final String addedBy;

  /// When it was added to the queue. The backend ranks songs with the same score by
  /// this time (the oldest first). `null` when the answer has none.
  final DateTime? addedAt;

  /// What the user voted: 1, -1 or 0.
  final int myVote;

  /// Did the user vote *up* for this song?
  bool get isMine => myVote == 1;

  /// The same song for the player and the mini player (the id is the Deezer one; the
  /// queue has no album).
  Track toTrack() {
    return Track(
      id: trackId,
      title: title,
      artist: artist,
      artworkUrl: artworkUrl,
      durationSec: durationSec,
      previewUrl: previewUrl,
    );
  }

  /// The same song with another score and another vote of the user (after a vote).
  QueueTrack withVote({required int score, required int myVote}) {
    return QueueTrack(
      id: id,
      trackId: trackId,
      title: title,
      artist: artist,
      artworkUrl: artworkUrl,
      durationSec: durationSec,
      previewUrl: previewUrl,
      score: score,
      addedBy: addedBy,
      addedAt: addedAt,
      myVote: myVote,
    );
  }

  /// Reads one row of the queue. Gives `null` when the row has no id. A title or an
  /// artist that is missing is *Untitled* and *Unknown artist*; an empty cover or an
  /// empty preview address is `null`; a number of the wrong type is 0 (a vote that is
  /// not 1 or -1 is 0); a value of the wrong type is ignored.
  static QueueTrack? fromAnswer(Object? row) {
    if (row is! Map) return null;
    final id = _text(row['id']);
    if (id.isEmpty) return null;
    final title = _text(row['title']);
    final artist = _text(row['artist']);
    final cover = _text(row['album_art_url']);
    final preview = _text(row['preview_audio_url']);
    final length = row['duration_sec'];
    final score = row['score'];
    final vote = row['my_vote'];
    return QueueTrack(
      id: id,
      trackId: _text(row['track_id']),
      title: title.isEmpty ? 'Untitled' : title,
      artist: artist.isEmpty ? 'Unknown artist' : artist,
      artworkUrl: cover.isEmpty ? null : cover,
      durationSec: length is num && length > 0 ? length.toInt() : 0,
      previewUrl: preview.isEmpty ? null : preview,
      score: score is num ? score.toInt() : 0,
      addedBy: _text(row['added_by']),
      addedAt: DateTime.tryParse(_text(row['added_at'])),
      myVote: vote is num && (vote == 1 || vote == -1) ? vote.toInt() : 0,
    );
  }

  static String _text(Object? value) => value is String ? value.trim() : '';
}
