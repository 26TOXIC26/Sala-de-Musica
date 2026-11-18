import 'track.dart';

enum PendingKind { addTrack, removeTrack, reorder }

class PendingChange {
  const PendingChange({
    required this.id,
    required this.kind,
    required this.playlistId,
    required this.playlistTitle,
    required this.songTitle,
    required this.createdAt,
    required this.data,
  });

  factory PendingChange.add({
    required String id,
    required String playlistId,
    required String playlistTitle,
    required Track track,
    required DateTime createdAt,
  }) {
    return PendingChange(
      id: id,
      kind: PendingKind.addTrack,
      playlistId: playlistId,
      playlistTitle: playlistTitle,
      songTitle: track.title,
      createdAt: createdAt,
      data: {
        'id': track.id,
        'title': track.title,
        'artist': track.artist,
        'artworkUrl': track.artworkUrl,
        'previewUrl': track.previewUrl,
        'durationSec': track.durationSec,
      },
    );
  }

  factory PendingChange.remove({
    required String id,
    required String playlistId,
    required String playlistTitle,
    required String songTitle,
    required String rowId,
    required DateTime createdAt,
  }) {
    return PendingChange(
      id: id,
      kind: PendingKind.removeTrack,
      playlistId: playlistId,
      playlistTitle: playlistTitle,
      songTitle: songTitle,
      createdAt: createdAt,
      data: {'rowId': rowId},
    );
  }

  factory PendingChange.reorder({
    required String id,
    required String playlistId,
    required String playlistTitle,
    required String songTitle,
    required String rowId,
    required double? previousPosition,
    required double? nextPosition,
    required int expectedVersion,
    required DateTime createdAt,
  }) {
    return PendingChange(
      id: id,
      kind: PendingKind.reorder,
      playlistId: playlistId,
      playlistTitle: playlistTitle,
      songTitle: songTitle,
      createdAt: createdAt,
      data: {
        'rowId': rowId,
        'previousPosition': previousPosition,
        'nextPosition': nextPosition,
        'expectedVersion': expectedVersion,
      },
    );
  }

  final String id;
  final PendingKind kind;
  final String playlistId;
  final String playlistTitle;
  final String songTitle;
  final DateTime createdAt;

  final Map<String, Object?> data;

  Track get track => Track(
    id: '${data['id']}',
    title: '${data['title']}',
    artist: '${data['artist']}',
    artworkUrl: data['artworkUrl'] as String?,
    previewUrl: data['previewUrl'] as String?,
    durationSec: (data['durationSec'] as num?)?.toInt() ?? 0,
  );

  String get rowId => '${data['rowId']}';

  double? get previousPosition =>
      (data['previousPosition'] as num?)?.toDouble();
  double? get nextPosition => (data['nextPosition'] as num?)?.toDouble();
  int get expectedVersion => (data['expectedVersion'] as num).toInt();

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind.name,
    'playlistId': playlistId,
    'playlistTitle': playlistTitle,
    'songTitle': songTitle,
    'createdAt': createdAt.toIso8601String(),
    'data': data,
  };

  static PendingChange? fromJson(Object? json) {
    if (json is! Map) return null;
    final kind = PendingKind.values.asNameMap()[json['kind']];
    final createdAt = DateTime.tryParse('${json['createdAt']}');
    final data = json['data'];
    if (kind == null || createdAt == null || data is! Map) return null;
    final id = json['id'];
    final playlistId = json['playlistId'];
    if (id is! String || playlistId is! String) return null;
    return PendingChange(
      id: id,
      kind: kind,
      playlistId: playlistId,
      playlistTitle: '${json['playlistTitle']}',
      songTitle: '${json['songTitle']}',
      createdAt: createdAt,
      data: Map<String, Object?>.from(data),
    );
  }
}
