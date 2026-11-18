import 'track.dart';

enum PlaylistRole {
  owner,

  editor,

  viewer;

  String get apiName => switch (this) {
    owner => 'OWNER',
    editor => 'EDITOR',
    viewer => 'VIEWER',
  };

  static PlaylistRole? fromAnswer(Object? value) {
    return switch (value) {
      'OWNER' => owner,
      'EDITOR' => editor,
      'VIEWER' => viewer,
      _ => null,
    };
  }
}

const String pendingRowPrefix = 'pending:';

class PlaylistTrack {
  const PlaylistTrack({
    required this.id,
    required this.trackId,
    required this.title,
    required this.artist,
    this.artworkUrl,
    this.previewUrl,
    this.durationSec = 0,
    this.position = 0,
    this.addedById = '',
    this.addedByName,
    this.addedAt,
  });

  final String id;
  final String trackId;
  final String title;
  final String artist;

  final String? artworkUrl;

  final String? previewUrl;

  final int durationSec;

  final double position;

  final String addedById;
  final String? addedByName;

  final DateTime? addedAt;

  bool get isPending => id.startsWith(pendingRowPrefix);

  Track toTrack() {
    return Track(
      id: trackId,
      title: title,
      artist: artist,
      artworkUrl: artworkUrl,
      previewUrl: previewUrl,
      durationSec: durationSec,
    );
  }

  PlaylistTrack withPosition(double position) {
    return PlaylistTrack(
      id: id,
      trackId: trackId,
      title: title,
      artist: artist,
      artworkUrl: artworkUrl,
      previewUrl: previewUrl,
      durationSec: durationSec,
      position: position,
      addedById: addedById,
      addedByName: addedByName,
      addedAt: addedAt,
    );
  }

  static PlaylistTrack? fromAnswer(Object? body) {
    if (body is! Map) return null;
    final id = _text(body['id']).trim();
    if (id.isEmpty) return null;
    final title = _text(body['title']).trim();
    final artist = _text(body['artist']).trim();
    final name = _text(body['added_by_name']).trim();
    return PlaylistTrack(
      id: id,
      trackId: _text(body['track_id']).trim(),
      title: title.isEmpty ? 'Untitled' : title,
      artist: artist.isEmpty ? 'Unknown artist' : artist,
      artworkUrl: _address(body['album_art_url']),
      previewUrl: _address(body['preview_audio_url']),
      durationSec: _number(body['duration_sec'])?.toInt() ?? 0,
      position: _number(body['position']) ?? 0,
      addedById: _text(body['added_by']).trim(),
      addedByName: name.isEmpty ? null : name,
      addedAt: _date(body['added_at']),
    );
  }
}

class ReorderResult {
  const ReorderResult({required this.version, required this.position});

  final int version;
  final double position;
}

class Playlist {
  const Playlist({
    required this.id,
    required this.title,
    this.description = '',
    this.creatorId = '',
    this.creatorName = 'Someone',
    this.creatorAvatarUrl,
    this.creatorPremium = false,
    this.isPublic = true,
    this.requiresLicense = false,
    this.version = 1,
    this.tracksCount = 0,
    this.myRole,
    this.membersCount = 0,
    this.tracks = const [],
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String title;
  final String description;

  final String creatorId;
  final String creatorName;
  final String? creatorAvatarUrl;

  final bool creatorPremium;

  final bool isPublic;

  final bool requiresLicense;

  final int version;

  final int tracksCount;

  final PlaylistRole? myRole;

  final int membersCount;

  final List<PlaylistTrack> tracks;

  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isMine => myRole == PlaylistRole.owner;

  bool get isShared =>
      myRole == PlaylistRole.editor || myRole == PlaylistRole.viewer;

  bool get inLibrary => myRole != null;

  Playlist withTracks(
    List<PlaylistTrack> tracks, {
    required int count,
    int? version,
  }) {
    return Playlist(
      id: id,
      title: title,
      description: description,
      creatorId: creatorId,
      creatorName: creatorName,
      creatorAvatarUrl: creatorAvatarUrl,
      creatorPremium: creatorPremium,
      isPublic: isPublic,
      requiresLicense: requiresLicense,
      version: version ?? this.version,
      tracksCount: count < 0 ? 0 : count,
      myRole: myRole,
      membersCount: membersCount,
      tracks: tracks,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  Playlist withSettingsOf(Playlist fresh) {
    return Playlist(
      id: id,
      title: fresh.title,
      description: fresh.description,
      creatorId: creatorId,
      creatorName: creatorName,
      creatorAvatarUrl: creatorAvatarUrl,
      creatorPremium: creatorPremium,
      isPublic: fresh.isPublic,
      requiresLicense: fresh.requiresLicense,
      version: version,
      tracksCount: tracksCount,
      myRole: myRole,
      membersCount: membersCount,
      tracks: tracks,
      createdAt: createdAt,
      updatedAt: fresh.updatedAt ?? updatedAt,
    );
  }

  Playlist withMembersCount(int count) {
    return Playlist(
      id: id,
      title: title,
      description: description,
      creatorId: creatorId,
      creatorName: creatorName,
      creatorAvatarUrl: creatorAvatarUrl,
      creatorPremium: creatorPremium,
      isPublic: isPublic,
      requiresLicense: requiresLicense,
      version: version,
      tracksCount: tracksCount,
      myRole: myRole,
      membersCount: count < 0 ? 0 : count,
      tracks: tracks,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  bool get canEdit =>
      myRole == PlaylistRole.owner || myRole == PlaylistRole.editor;

  bool get isCollaborative => membersCount > 1;

  int get totalSeconds {
    var total = 0;
    for (final track in tracks) {
      total += track.durationSec;
    }
    return total;
  }

  static Playlist? fromAnswer(Object? body) {
    if (body is! Map) return null;
    final id = _text(body['id']).trim();
    if (id.isEmpty) return null;
    final title = _text(body['title']).trim();
    final creator = _text(body['creator_name']).trim();
    final rows = body['tracks'];
    final tracks = rows is List
        ? [for (final row in rows) ?PlaylistTrack.fromAnswer(row)]
        : const <PlaylistTrack>[];
    return Playlist(
      id: id,
      title: title.isEmpty ? 'Untitled playlist' : title,
      description: _text(body['description']).trim(),
      creatorId: _text(body['creator']).trim(),
      creatorName: creator.isEmpty ? 'Someone' : creator,
      creatorAvatarUrl: _address(body['creator_avatar']),
      creatorPremium: body['creator_is_premium'] == true,
      isPublic: body['is_public'] != false,
      requiresLicense: body['requires_license'] == true,
      version: _number(body['version'])?.toInt() ?? 1,
      tracksCount: _number(body['tracks_count'])?.toInt() ?? tracks.length,
      myRole: PlaylistRole.fromAnswer(body['my_role']),
      membersCount: _number(body['members_count'])?.toInt() ?? 0,
      tracks: tracks,
      createdAt: _date(body['created_at']),
      updatedAt: _date(body['updated_at']),
    );
  }
}

String _text(Object? value) => value is String ? value : '';

String? _address(Object? value) {
  final text = _text(value).trim();
  return text.isEmpty ? null : text;
}

double? _number(Object? value) => value is num ? value.toDouble() : null;

DateTime? _date(Object? value) {
  return value is String ? DateTime.tryParse(value) : null;
}
