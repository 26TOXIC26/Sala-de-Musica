import 'track.dart';

/// What the user did offline in the Playlist Editor (bonus VI.4, *Offline Mode*).
enum PendingKind {
  /// A song added at the end of a playlist.
  addTrack,

  /// A song taken out of a playlist.
  removeTrack,

  /// A song dropped in another place of a playlist.
  reorder,
}

/// One change that the user made while the server could not be reached, kept on the phone
/// until the server can be reached again (see `OfflineSync`). The words that tell the user
/// about it (*Late Night Coding Radio*, *Blinding Lights*) are saved with it, so the report
/// can name them even when the playlist was deleted meanwhile.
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

  /// A song added (offline) at the end of a playlist.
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

  /// A song taken out (offline). [rowId] is the id of the row of the playlist.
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

  /// A song moved (offline). The numbers are the ones of `PlaylistsRepository.reorderTrack`:
  /// the songs just above and just below it after the move, and the version of the order
  /// that the phone had seen.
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

  /// A key of the queue. The row that shows the song in the editor, while it waits, is
  /// `pending:` and this id (see `PlaylistTrack.isPending`).
  final String id;
  final PendingKind kind;
  final String playlistId;
  final String playlistTitle;
  final String songTitle;
  final DateTime createdAt;

  /// What the call needs (see the factories).
  final Map<String, Object?> data;

  /// The song of an [PendingKind.addTrack].
  Track get track => Track(
    id: '${data['id']}',
    title: '${data['title']}',
    artist: '${data['artist']}',
    artworkUrl: data['artworkUrl'] as String?,
    previewUrl: data['previewUrl'] as String?,
    durationSec: (data['durationSec'] as num?)?.toInt() ?? 0,
  );

  /// The row of a [PendingKind.removeTrack] or a [PendingKind.reorder].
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

  /// Reads a saved change, or gives `null` when what was saved is broken (a change that
  /// cannot be read is dropped, and the app starts without it).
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
