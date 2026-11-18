import 'track.dart';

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

  final String id;

  final String trackId;

  final String title;
  final String artist;

  final String? artworkUrl;

  final int durationSec;

  final String? previewUrl;

  final int score;

  final String addedBy;

  final DateTime? addedAt;

  final int myVote;

  bool get isMine => myVote == 1;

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
