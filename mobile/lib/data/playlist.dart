import 'track.dart';

/// What a user can do in a playlist (`my_role` of `GET playlists/`).
///
/// A user who only *sees* a public playlist has no role: the app keeps `null` for that.
enum PlaylistRole {
  /// The creator.
  owner,

  /// Can add, remove and move songs.
  editor,

  /// Can only look (when the playlist has the license that only invited members edit).
  viewer;

  /// The word of the backend (`OWNER`, `EDITOR`, `VIEWER`).
  String get apiName => switch (this) {
    owner => 'OWNER',
    editor => 'EDITOR',
    viewer => 'VIEWER',
  };

  /// Reads `OWNER`, `EDITOR` or `VIEWER`. Anything else (`null`, a word that this app
  /// does not know) is `null`.
  static PlaylistRole? fromAnswer(Object? value) {
    return switch (value) {
      'OWNER' => owner,
      'EDITOR' => editor,
      'VIEWER' => viewer,
      _ => null,
    };
  }
}

/// The start of the id of a row that the user added **offline** and that the server does not
/// have yet (bonus VI.4): the row is `pending:` and the key of the waiting change.
const String pendingRowPrefix = 'pending:';

/// One song of a playlist, as the `tracks` of `GET playlists/` and `GET playlists/{id}/`
/// give it.
///
/// [id] is the id of the **row** in the playlist (the address of a remove and of a move
/// needs it); [trackId] is the id of the song at Deezer. [position] is a number with a
/// fraction: moving a song changes only its own number (plan 5.9).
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

  /// The address of the cover, or `null` when there is none.
  final String? artworkUrl;

  /// The address of the 30 second preview, or `null` when Deezer has none.
  final String? previewUrl;

  /// The length of the whole song, in seconds.
  final int durationSec;

  final double position;

  /// Who added the song: the id, and the name of today (`null` when the account is
  /// gone).
  final String addedById;
  final String? addedByName;

  /// When the song was added, or `null` when the answer has no time.
  final DateTime? addedAt;

  /// `true` for a song added offline that waits to be sent (see [pendingRowPrefix]): it shows
  /// in the list with the note *Waiting to sync*, and it cannot be moved until it is sent.
  bool get isPending => id.startsWith(pendingRowPrefix);

  /// Converts to a [Track] for the audio player.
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

  /// The same song with another [position] (the song was moved).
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

  /// Reads one song. Gives `null` when the row has no id. A title or an artist that is
  /// missing is *Untitled* and *Unknown artist*; an empty cover or preview address is
  /// `null`; a number of the wrong type is 0.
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

/// What the backend says when it saved a move (`PUT playlists/{id}/reorder/`): the new
/// version of the order, and the number that it gave to the moved song.
class ReorderResult {
  const ReorderResult({required this.version, required this.position});

  final int version;
  final double position;
}

/// One playlist, as `GET playlists/` gives it (every playlist has its `tracks`, so the
/// Library needs no other call).
///
/// A playlist has a creator, a title, a description, a visibility ([isPublic]), a license
/// ([requiresLicense]: only invited members edit), a [version] for the order of its songs,
/// the role of the user ([myRole]) and the number of members. It has **no picture**: the
/// app draws the covers of its first songs.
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

  /// The id and the name of the creator, and the address of their photo (`null`: none).
  final String creatorId;
  final String creatorName;
  final String? creatorAvatarUrl;

  /// `true` when the creator is on the Premium offer (bonus VI.3): the ring around their picture.
  final bool creatorPremium;

  /// `true`: anybody can find and open the playlist. `false`: only its members.
  final bool isPublic;

  /// The license *only invited members can edit*. Without it, everybody who can see the
  /// playlist can edit it.
  final bool requiresLicense;

  /// The counter of the order of the songs (plan 5.12).
  final int version;

  /// The number of songs (the backend counts them, the same as [tracks]).
  final int tracksCount;

  /// What the user is in this playlist, or `null` for a public playlist that the user
  /// only sees.
  final PlaylistRole? myRole;

  /// How many people are in the playlist, the creator included.
  final int membersCount;

  /// The songs, in the order of the playlist.
  final List<PlaylistTrack> tracks;

  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// The user made it.
  bool get isMine => myRole == PlaylistRole.owner;

  /// The user is in it, but somebody else made it.
  bool get isShared =>
      myRole == PlaylistRole.editor || myRole == PlaylistRole.viewer;

  /// The user is a member (a creator, an editor or a viewer). This is *their library*; a
  /// public playlist that they only see is not in it.
  bool get inLibrary => myRole != null;

  /// The same playlist with another list of songs and another count (a song was added or
  /// removed here, and the backend did not send the playlist again). [version] is the new
  /// version of the order when the backend gave one (a move was saved); `null` keeps it.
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

  /// The same playlist with the settings of [fresh], the answer of `PATCH playlists/{id}/`:
  /// the title, the description, the two rules and the time of the change. The songs, the
  /// version and the people stay (the answer has the songs of its own moment, and the live
  /// link keeps them current).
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

  /// The same playlist with another number of people (somebody was removed here, and the
  /// backend did not send the playlist again).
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

  /// The user is the creator or an editor.
  bool get canEdit =>
      myRole == PlaylistRole.owner || myRole == PlaylistRole.editor;

  /// More than one person is in it.
  bool get isCollaborative => membersCount > 1;

  /// The length of all the songs, in seconds.
  int get totalSeconds {
    var total = 0;
    for (final track in tracks) {
      total += track.durationSec;
    }
    return total;
  }

  /// Reads one playlist. Gives `null` when the row has no id. A title that is not written
  /// is *Untitled playlist* and a name that is not written is *Someone*; a number of the
  /// wrong type is ignored (a count that is missing is the number of songs that came,
  /// and a version that is missing is 1); `is_public` is `true` unless it is `false`; a
  /// role that this app does not know is `null`.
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

/// A web address, or `null` when it is missing or empty.
String? _address(Object? value) {
  final text = _text(value).trim();
  return text.isEmpty ? null : text;
}

double? _number(Object? value) => value is num ? value.toDouble() : null;

DateTime? _date(Object? value) {
  return value is String ? DateTime.tryParse(value) : null;
}
