import 'dart:convert';

import 'package:app/core/location/distance.dart';
import 'package:dio/dio.dart';

import 'fake_http_adapter.dart';

// A fake backend that acts like the real one for the login tokens (plan.md 3.1):
// an access token is good until a test says it is old, and a refresh token is
// good **once** (the backend *rotates* it: it blocks the old one as soon as it
// is used). So a second refresh with the same token is refused, like for real,
// and a test fails if the app does it.

ResponseBody jsonAnswer(String body, int status) {
  return ResponseBody.fromString(
    body,
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

/// One device as `GET devices/` of the real backend answers it (mini phase 7.4; the
/// shape of `backend/apps/devices/serializers.py`).
Map<String, Object?> deviceRow({
  required String id,
  required String name,
  String? clientId,
  bool online = false,
  String? lastSeen,
  Map<String, Object?>? nowPlaying,
  List<Map<String, Object?>> delegations = const [],
}) => {
  'id': id,
  'client_id': clientId ?? 'client-$id',
  'name': name,
  'platform': 'Android',
  'app_version': '1.0.0',
  'is_online': online,
  'last_seen': lastSeen,
  'now_playing': nowPlaying,
  'delegations': [...delegations],
  'created_at': '2026-10-28T09:00:00Z',
  'updated_at': '2026-10-28T09:00:00Z',
};

/// A device that a friend gave to the user, as `GET devices/shared-with-me/` of the
/// real backend answers it (mini phase 7.5).
Map<String, Object?> sharedDeviceRow({
  required String id,
  required String name,
  String ownerId = 'u-bob',
  String ownerName = 'Bob Dylan',
  bool ownerPremium = false,
  String scope = 'FULL',
  bool online = false,
  String? lastSeen,
  Map<String, Object?>? nowPlaying,
}) => {
  'id': id,
  'name': name,
  'platform': 'Android',
  'is_online': online,
  'last_seen': lastSeen,
  'now_playing': nowPlaying,
  'owner': {
    'id': ownerId,
    'display_name': ownerName,
    'avatar_url': null,
    'is_premium': ownerPremium,
  },
  'scope': scope,
  'created_at': '2026-10-28T09:00:00Z',
};

/// A friend who controls a device, as the list of the devices gives it.
Map<String, Object?> delegationRow(
  String userId,
  String name,
  String scope, {
  String? avatar,
  bool premium = false,
}) => {
  'user': {
    'id': userId,
    'display_name': name,
    'avatar_url': avatar,
    'is_premium': premium,
  },
  'scope': scope,
  'created_at': '2026-10-28T09:00:00Z',
  'updated_at': '2026-10-28T09:00:00Z',
};

/// One event as `GET events/` of the real backend answers it (read on 2026-10-25;
/// the default is the seed event *42 School Rooftop Party*). A test gives the values
/// that it needs.
Map<String, Object?> sampleEvent({
  String id = '1e684429-2d40-4da5-8f23-37ad4b691cf7',
  String title = '42 School Rooftop Party',
  String description = 'Live collaborative queue for the weekend party at 42!',
  String creator = '68b53d36-6477-48ac-b1c1-5bd535e9d10d',
  String creatorName = 'Alice Wonder',
  String? creatorAvatar,
  bool creatorPremium = false,
  bool isPublic = true,
  bool requiresInviteLicense = false,
  bool requiresGeoTimeLicense = false,
  double? latitude = 48.8966,
  double? longitude = 2.3184,
  double? radius = 300.0,
  String? windowStart,
  String? windowEnd,
  int tracks = 3,
  String createdAt = '2026-10-18T17:33:58.525824Z',
  bool isInvited = false,
  bool canVote = true,
}) => {
  'id': id,
  'title': title,
  'description': description,
  'creator': creator,
  'creator_name': creatorName,
  'creator_avatar': creatorAvatar,
  'creator_is_premium': creatorPremium,
  'is_public': isPublic,
  'requires_invite_license': requiresInviteLicense,
  'requires_geo_time_license': requiresGeoTimeLicense,
  'geo_latitude': latitude,
  'geo_longitude': longitude,
  'geo_radius_meters': radius,
  'time_window_start': windowStart,
  'time_window_end': windowEnd,
  'tracks_count': tracks,
  'created_at': createdAt,
  'is_invited': isInvited,
  'can_vote': canVote,
};

/// One song of a playlist, as the `tracks` of `GET playlists/` of the real backend answer it
/// (read on 2026-10-27; the defaults are the first song of the seed playlist).
Map<String, Object?> samplePlaylistTrack({
  String id = '44367cf3-231f-426b-b85d-ef740149aec4',
  String trackId = '101',
  String title = 'Resonance',
  String artist = 'HOME',
  String? art,
  String? preview,
  int duration = 240,
  double position = 1000.0,
  String addedBy = 'f6b3ed2d-f61d-49e6-876f-12e40ce11556',
  String? addedByName = 'Bob Dylan',
  String addedAt = '2026-10-18T17:33:58.555022Z',
}) => {
  'id': id,
  'track_id': trackId,
  'title': title,
  'artist': artist,
  'album_art_url': art,
  'preview_audio_url': preview,
  'duration_sec': duration,
  'position': position,
  'added_by': addedBy,
  'added_by_name': addedByName,
  'added_at': addedAt,
};

/// One person of a playlist, as `GET playlists/{id}/members/` of the real backend answers it
/// (read on 2026-10-27; the default is the creator of the seed playlist).
Map<String, Object?> samplePlaylistMember({
  String id = 'd2bb89c0-104b-465b-acf0-7ab27b908db3',
  String user = 'f6b3ed2d-f61d-49e6-876f-12e40ce11556',
  String userName = 'Bob Dylan',
  String? avatar,
  bool premium = false,
  String role = 'OWNER',
  String joinedAt = '2026-10-18T17:33:58.545000Z',
}) => {
  'id': id,
  'user': user,
  'user_name': userName,
  'user_avatar': avatar,
  'user_is_premium': premium,
  'role': role,
  'joined_at': joinedAt,
};

/// One playlist as `GET playlists/` of the real backend answers it (read on 2026-10-27).
/// The default is the seed playlist *Late Night Coding Radio* **for Bob** (he made it; for
/// Alice `myRole` is `EDITOR`): `tracks` is the list of songs, and `tracksCount` is
/// the number that the backend counts (a test may give a number and fewer songs).
Map<String, Object?> samplePlaylist({
  String id = 'bc1cc07a-3f31-418b-8019-ea0094138a6c',
  String title = 'Late Night Coding Radio',
  String? description = 'Real-time collaborative playlist for coding sessions',
  String creator = 'f6b3ed2d-f61d-49e6-876f-12e40ce11556',
  String creatorName = 'Bob Dylan',
  String? creatorAvatar,
  bool creatorPremium = false,
  bool isPublic = true,
  bool requiresLicense = false,
  int version = 1,
  int? tracksCount,
  String? myRole = 'OWNER',
  int members = 2,
  List<Map<String, Object?>>? tracks,
  String createdAt = '2026-10-18T17:33:58.542038Z',
  String updatedAt = '2026-10-18T17:33:58.542055Z',
}) {
  final songs =
      tracks ??
      [
        samplePlaylistTrack(),
        samplePlaylistTrack(
          id: '31d85db2-0639-4edc-863b-329f623c1a43',
          trackId: '102',
          title: 'Midnight City',
          artist: 'M83',
          position: 2000.0,
        ),
        samplePlaylistTrack(
          id: '3eddcd93-8c37-495a-8bce-9064163d27d6',
          trackId: '103',
          title: 'Strobe',
          artist: 'deadmau5',
          position: 3000.0,
        ),
      ];
  return {
    'id': id,
    'title': title,
    'description': description,
    'creator': creator,
    'creator_name': creatorName,
    'creator_avatar': creatorAvatar,
    'creator_is_premium': creatorPremium,
    'is_public': isPublic,
    'requires_license': requiresLicense,
    'version': version,
    'tracks_count': tracksCount ?? songs.length,
    'my_role': myRole,
    'members_count': members,
    'tracks': songs,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };
}

/// What plays in a room, as `GET events/{id}/playback/` and the message `PLAYBACK` of the socket of the
/// real backend say it (2026-11-18, the clock of the room): [track] is a row of the queue
/// ([sampleQueueRow]) or `null`, [startedAt] and [serverTime] are in milliseconds since 1970 on the clock
/// of the server, and a song plays 30 seconds.
Map<String, Object?> playbackRow({
  String status = 'LIVE',
  Map<String, Object?>? track,
  required int serverTime,
  int? startedAt,
  int lengthMs = 30000,
  int cycle = 0,
}) {
  final started = track == null ? null : (startedAt ?? serverTime);
  final ends = started == null ? null : started + lengthMs;
  return {
    'type': 'PLAYBACK',
    'status': status,
    'server_time': serverTime,
    'window_start': null,
    'window_end': null,
    'track': track,
    'started_at': started,
    'position_ms': started == null
        ? null
        : (serverTime - started).clamp(0, lengthMs),
    'length_ms': lengthMs,
    'ends_at': ends,
    'next_change_at': ends,
    'cycle': cycle,
  };
}

/// One row of the queue of an event, as `GET events/{id}/queue/` of the real backend
/// answers it (read on 2026-10-25; the defaults are the first song of the seed room).
Map<String, Object?> sampleQueueRow({
  String id = 'ce69a2ce-b929-47f5-9fcd-471153bee40a',
  String trackId = '3135556',
  String title = 'Harder, Better, Faster, Stronger',
  String artist = 'Daft Punk',
  String? art,
  int duration = 224,
  String? preview,
  int score = 15,
  String addedBy = '68b53d36-6477-48ac-b1c1-5bd535e9d10d',
  String addedAt = '2026-10-18T17:33:58.529696Z',
  int myVote = 0,
}) => {
  'id': id,
  'track_id': trackId,
  'title': title,
  'artist': artist,
  'album_art_url': art,
  'duration_sec': duration,
  'preview_audio_url': preview,
  'score': score,
  'added_by': addedBy,
  'added_at': addedAt,
  'my_vote': myVote,
};

/// The queue of the seed room of the real backend: three songs of Daft Punk, the highest
/// score first.
List<Map<String, Object?>> seedQueue() => [
  sampleQueueRow(),
  sampleQueueRow(
    id: '804baef8-ed1e-4836-a5bd-7f51afa55ecc',
    trackId: '1109731',
    title: 'One More Time',
    duration: 320,
    score: 12,
  ),
  sampleQueueRow(
    id: 'e22ca825-aff9-4d9f-8457-e8a2df094e8a',
    trackId: '657515',
    title: 'Around the World',
    duration: 429,
    score: 7,
  ),
];

/// A profile as `GET users/me/` of the real backend answers it (the shape was
/// read on the real backend in 2.8). It is the person of the Figma frame of the
/// Profile page: the tests of the Profile page use it.
Map<String, Object?> sampleProfile() => {
  'id': '68b53d36-6477-48ac-b1c1-5bd535e9d10d',
  'email': 'maya@studio.cc',
  'display_name': 'Maya Lin',
  'avatar_url': null,
  'public_bio':
      '“Sound designer & selector based in Brooklyn. Curating late night '
      'vinyl & democratic listening sessions.”',
  'friends_only_bio':
      'Crate-digging at my place on Sundays. Bring a record to swap.',
  'private_notes':
      'Set list ideas for the rooftop night. Backup playlist: late night soul.',
  'music_preferences': [
    'Soul',
    'Neo-Psychedelia',
    'Japanese City Pop',
    'Deep House',
  ],
  'date_joined': '2026-10-18T17:33:58.397506Z',
};

/// The id of the user of [sampleProfile] (the user who is logged in in the tests).
const sampleUserId = '68b53d36-6477-48ac-b1c1-5bd535e9d10d';

/// One row of `GET users/friendships/` as the real backend answers it (read on
/// 2026-10-23): the two users with their names and pictures, the status, a date.
Map<String, Object?> friendshipRow({
  required String id,
  required String senderId,
  required String senderName,
  required String receiverId,
  required String receiverName,
  String status = 'ACCEPTED',
  String? senderAvatar,
  String? receiverAvatar,
  bool senderPremium = false,
  bool receiverPremium = false,
}) {
  return {
    'id': id,
    'sender': senderId,
    'sender_name': senderName,
    'sender_avatar': senderAvatar,
    'sender_is_premium': senderPremium,
    'receiver': receiverId,
    'receiver_name': receiverName,
    'receiver_avatar': receiverAvatar,
    'receiver_is_premium': receiverPremium,
    'status': status,
    'created_at': '2026-10-18T17:33:58.522362Z',
  };
}

/// The friendships of the user of [sampleProfile]: Bob (accepted, the user sent
/// it), Dina (accepted, Dina sent it), Cara (waiting, Cara sent it) and Eve
/// (refused, the user sent it). Only Bob and Dina are friends.
List<Map<String, Object?>> sampleFriendships() => [
  friendshipRow(
    id: 'f-1',
    senderId: sampleUserId,
    senderName: 'Maya Lin',
    receiverId: 'u-bob',
    receiverName: 'Bob Dylan',
  ),
  friendshipRow(
    id: 'f-2',
    senderId: 'u-dina',
    senderName: 'dina Lopez',
    senderAvatar: 'https://example.com/dina.png',
    receiverId: sampleUserId,
    receiverName: 'Maya Lin',
  ),
  friendshipRow(
    id: 'f-3',
    senderId: 'u-cara',
    senderName: 'Cara Nel',
    receiverId: sampleUserId,
    receiverName: 'Maya Lin',
    status: 'PENDING',
  ),
  friendshipRow(
    id: 'f-4',
    senderId: sampleUserId,
    senderName: 'Maya Lin',
    receiverId: 'u-eve',
    receiverName: 'Eve Hart',
    status: 'REJECTED',
  ),
];

/// One public profile as `GET users/search/` and `GET users/{id}/` answer it for a
/// stranger (read on 2026-10-24): the name, the picture, the public bio and the
/// genres, and (since 2026-11-17, bonus VI.3) `is_premium`: whether the account is on the Premium
/// offer, only a yes or no. (A friend also gets `friends_only_bio`.)
Map<String, Object?> publicProfileRow({
  required String id,
  required String name,
  String? avatar,
  String bio = '',
  List<String> genres = const [],
  bool premium = false,
}) {
  return {
    'id': id,
    'display_name': name,
    'avatar_url': avatar,
    'public_bio': bio,
    'music_preferences': genres,
    'is_premium': premium,
  };
}

/// The other users of the fake backend: the 4 of [sampleFriendships], and 2
/// strangers (Finn and Gus).
List<Map<String, Object?>> samplePeople() => [
  publicProfileRow(
    id: 'u-bob',
    name: 'Bob Dylan',
    bio: 'Rock, Indie and Jazz enthusiast',
    genres: ['Rock', 'Jazz', 'Blues'],
  ),
  publicProfileRow(
    id: 'u-dina',
    name: 'dina Lopez',
    avatar: 'https://example.com/dina.png',
    bio: 'Bass player',
    genres: ['Funk'],
  ),
  publicProfileRow(id: 'u-cara', name: 'Cara Nel', genres: ['Pop', 'Indie']),
  publicProfileRow(id: 'u-eve', name: 'Eve Hart', bio: 'Vinyl only'),
  publicProfileRow(
    id: 'u-finn',
    name: 'Finn Park',
    bio: 'Late night selector',
    genres: ['Deep House', 'Techno', 'Ambient'],
  ),
  publicProfileRow(id: 'u-gus', name: 'Gus Hill'),
];

/// One song as `GET music/search/` of the real backend answers it (read on
/// 2026-10-24): the id as a text, the cover and the preview as addresses (a song
/// that Deezer has no preview for has an empty text), the length in seconds.
Map<String, Object?> trackRow({
  required String id,
  required String title,
  String artist = 'Daft Punk',
  String album = 'Discovery',
  String cover = 'https://cdn-images.example.com/cover.jpg',
  int seconds = 300,
  String preview = 'https://cdnt-preview.example.com/preview.mp3',
}) {
  return {
    'track_id': id,
    'title': title,
    'artist': artist,
    'album': album,
    'album_art_url': cover,
    'duration_sec': seconds,
    'preview_audio_url': preview,
  };
}

/// The songs that the fake search knows: 3 of Daft Punk (one with no preview) and
/// one of Tame Impala.
List<Map<String, Object?>> sampleTrackRows() => [
  trackRow(
    id: '1',
    title: 'Get Lucky',
    album: 'Random Access Memories',
    seconds: 369,
  ),
  trackRow(id: '2', title: 'One More Time', seconds: 320),
  trackRow(id: '3', title: 'Digital Love', seconds: 301, preview: ''),
  trackRow(
    id: '4',
    title: 'Let It Happen',
    artist: 'Tame Impala',
    album: 'Currents',
    seconds: 467,
  ),
];

/// The problems that the real backend finds in a `PATCH users/me/`, by field
/// (the same sentences).
Map<String, List<String>> _profileProblems(Map<Object?, Object?> body) {
  final problems = <String, List<String>>{};

  if (body.containsKey('display_name')) {
    final name = body['display_name'];
    if (name == null) {
      problems['display_name'] = ['This field may not be null.'];
    } else if (name is String) {
      final text = name.trim();
      if (text.isEmpty) {
        problems['display_name'] = ['This field may not be blank.'];
      } else if (text.runes.length > 150) {
        problems['display_name'] = [
          'Ensure this field has no more than 150 characters.',
        ];
      }
    }
  }

  if (body.containsKey('music_preferences') &&
      body['music_preferences'] == null) {
    problems['music_preferences'] = ['This field may not be null.'];
  }
  return problems;
}

/// A fake backend with the rules of the real one.
class FakeAuthBackend {
  /// The access token that the backend accepts now.
  String validAccess = 'access-1';

  /// The only refresh token that the backend accepts now. After a refresh it is
  /// the new one.
  String validRefresh = 'refresh-1';

  /// How many times `auth/refresh/` was called.
  int refreshCalls = 0;

  /// The number of the next pair of tokens: `access-2` / `refresh-2`.
  int _next = 2;

  /// Changes how `auth/refresh/` answers (to make it fail).
  Future<ResponseBody> Function(RequestOptions options)? refreshAnswer;

  /// The refresh tokens that `auth/logout/` received, in order.
  final List<Object?> logoutBodies = [];

  /// The password of the user, for `auth/change-password/`. A good change puts
  /// the new one here.
  String password = 'OldSecret123';

  /// What `auth/change-password/` received (the body), in order.
  final List<Map<Object?, Object?>> changePasswordBodies = [];

  /// What `GET users/me/` answers. A test changes it.
  Map<String, Object?> profile = sampleProfile();

  /// How many times `GET users/me/` was called.
  int profileCalls = 0;

  /// Changes how `GET users/me/` answers (to make it slow or to make it fail).
  Future<ResponseBody> Function(RequestOptions options)? profileAnswer;

  /// What `GET users/friendships/` answers. A test changes it.
  List<Map<String, Object?>> friendships = sampleFriendships();

  /// How many times `GET users/friendships/` was called.
  int friendshipsCalls = 0;

  /// Changes how `GET users/friendships/` answers (to make it slow or to fail).
  Future<ResponseBody> Function(RequestOptions options)? friendshipsAnswer;

  /// What `GET events/` answers: the events that the user can see. A test changes
  /// it. It starts with the seed event of the real backend.
  List<Map<String, Object?>> events = [sampleEvent()];

  /// What `GET events/invitations/` answers. A test changes it.
  List<Map<String, Object?>> invitations = [];

  /// How many times `GET events/` and `GET events/invitations/` were called.
  int eventsCalls = 0;
  int invitationsCalls = 0;

  /// Change how `GET events/` and `GET events/invitations/` answer (to make them
  /// slow or to make them fail).
  Future<ResponseBody> Function(RequestOptions options)? eventsAnswer;
  Future<ResponseBody> Function(RequestOptions options)? invitationsAnswer;

  /// What `GET playlists/` answers: the playlists that the user can see. A test changes it.
  /// It starts with the seed playlist of the real backend (as Bob sees it).
  List<Map<String, Object?>> playlists = [samplePlaylist()];

  /// How many times `GET playlists/` was called.
  int playlistsCalls = 0;

  /// The people of each playlist, by id of the playlist, as `GET playlists/{id}/members/`
  /// answers. A playlist that is in [playlists] and not here has its creator only. A test
  /// changes it.
  Map<String, List<Map<String, Object?>>> playlistMembers = {
    'bc1cc07a-3f31-418b-8019-ea0094138a6c': [
      samplePlaylistMember(),
      samplePlaylistMember(
        id: '7a0d1b5e-5cbb-4f2c-9d0e-0b9d3a1c9e11',
        user: '68b53d36-6477-48ac-b1c1-5bd535e9d10d',
        userName: 'Alice Wonder',
        role: 'EDITOR',
        joinedAt: '2026-10-18T17:33:58.560000Z',
      ),
    ],
  };

  /// How many times `GET playlists/{id}/` and `GET playlists/{id}/members/` were called.
  int playlistDetailCalls = 0;
  int playlistMembersCalls = 0;

  /// Change how `GET playlists/{id}/` and `GET playlists/{id}/members/` answer (to make them
  /// slow or to make them fail).
  Future<ResponseBody> Function(RequestOptions options)? playlistDetailAnswer;
  Future<ResponseBody> Function(RequestOptions options)? playlistMembersAnswer;

  /// The bodies that `POST playlists/` received, in order (the sheet *New playlist*). The
  /// fake makes a playlist from the values of the body (the user is its owner, with no
  /// song) and puts it first in [playlists]; it answers 400 for a blank title, like the
  /// real backend, and 400 for a title of more than 200 characters.
  final List<Map<String, Object?>> createdPlaylists = [];

  /// Changes how `POST playlists/` answers (to make it slow or to make it fail).
  Future<ResponseBody> Function(RequestOptions options)? createPlaylistAnswer;

  /// Changes how `GET playlists/` answers (to make it slow or to make it fail).
  Future<ResponseBody> Function(RequestOptions options)? playlistsAnswer;

  /// The bodies that `POST playlists/{id}/tracks/` received, in order (the search sheet of the
  /// editor). The fake puts the song at the end of the playlist (the next position, the user
  /// as `added_by`, [addedPlaylistTrackAt] as `added_at`) and answers 201 with the row, like
  /// the real backend; a playlist with the license where the user is not the owner or an
  /// editor is a 403 (`error`), and an id that is not in [playlists] is a 404.
  final List<Map<String, Object?>> addedPlaylistTracks = [];

  /// The time (UTC, as the backend writes it) that the fake gives to a song it adds.
  String addedPlaylistTrackAt = '2026-10-27T12:00:00Z';

  /// The ids of the rows that `DELETE playlists/{id}/tracks/{rowId}/` received, in order. A
  /// row that is not in the playlist is a 404, like the real backend.
  final List<String> removedPlaylistTracks = [];

  /// The bodies that `PUT playlists/{id}/reorder/` received, in order (a saved move). Like the
  /// real backend, the fake answers 409 when `expected_version` is not the version of the
  /// playlist, 403 for a licensed playlist where the user is not the owner or an editor, and
  /// 404 for an id that is not in [playlists]; a good move gives the song the number of the
  /// rule of the backend (the middle between its neighbours, 1000 after the last one, half of
  /// the first one) and adds 1 to the version.
  final List<Map<String, Object?>> reorders = [];

  /// What `PATCH playlists/{id}/members/{userId}/` received (the Members page): the id of the
  /// person and the body, in order; and the ids that `DELETE ...` took out. Like the real
  /// backend: only the creator changes a role (a 403 for the others), the role of the owner
  /// cannot change and the owner cannot be removed (a 400), a person may remove themselves
  /// (they leave), anybody else needs the creator (a 403), and a person who is not in the
  /// playlist is a 404. The people and `members_count` change.
  final List<Map<String, Object?>> changedRoles = [];
  final List<String> removedMembers = [];

  /// The bodies that `POST playlists/{id}/members/` received, in order (the sheet *Invite
  /// friends*): `{user_id, role, playlist}`. Like the real backend: only the creator may (a
  /// 403), the role must be `EDITOR` or `VIEWER` (a 400), a person that is not known is a
  /// 404, the owner cannot be added again (a 400), and a person who is in already takes the
  /// new role. The answer is a sentence only. The people stay in the order of the real
  /// backend (the owner, the editors, the viewers; the oldest first) and `members_count`
  /// changes. The fake knows the people of [friendships] and the user.
  final List<Map<String, Object?>> invitedMembers = [];

  /// Changes how `POST playlists/{id}/members/` answers (to make it slow or to make it fail).
  Future<ResponseBody> Function(RequestOptions options)? inviteMemberAnswer;

  /// Change how changing a role and removing a person answer (to make them slow or to make
  /// them fail).
  Future<ResponseBody> Function(RequestOptions options)? changeRoleAnswer;
  Future<ResponseBody> Function(RequestOptions options)? removeMemberAnswer;

  /// The bodies that `PATCH playlists/{id}/` received, in order (the sheet *Playlist
  /// settings*). The fake changes the fields that came (`title`, `description`, `is_public`,
  /// `requires_license`), sets `updated_at` to [patchedPlaylistAt], and answers 200 with the
  /// playlist. Like the real backend after mini phase 5.17, only the owner may (a 403 for the
  /// others); a blank title and a title of more than 200 characters are a 400, and an id that
  /// is not in [playlists] is a 404.
  final List<Map<String, Object?>> patchedPlaylists = [];

  /// The time that the fake gives to a playlist that it changed.
  String patchedPlaylistAt = '2026-10-27T12:30:00Z';

  /// Changes how `PATCH playlists/{id}/` answers (to make it slow or to make it fail).
  Future<ResponseBody> Function(RequestOptions options)? patchPlaylistAnswer;

  /// Changes how `PUT playlists/{id}/reorder/` answers (to make it slow or to make it fail).
  Future<ResponseBody> Function(RequestOptions options)? reorderAnswer;

  /// While this is set, a `PUT playlists/{id}/reorder/` waits for it before the fake works on
  /// it (a test keeps a save in flight, and lets it go when it wants).
  Future<void>? holdReorders;

  /// Another user saves a move that this phone does not know about yet: the song gets the
  /// number [position] and the version goes up by one, so the next move of this phone is a 409.
  void anotherUserMoves(String playlistId, String rowId, double position) {
    playlists = [
      for (final row in playlists)
        if (row['id'] == playlistId)
          {
            ...row,
            'version': (row['version'] as int) + 1,
            'tracks':
                ([
                  for (final track in row['tracks'] as List)
                    (track as Map<String, Object?>)['id'] == rowId
                        ? {...track, 'position': position}
                        : track,
                ]..sort(
                  (a, b) => ((a as Map)['position'] as num).compareTo(
                    (b as Map)['position'] as num,
                  ),
                )),
          }
        else
          row,
    ];
  }

  /// Change how adding and removing a song of a playlist answer (to make them slow or to
  /// make them fail).
  Future<ResponseBody> Function(RequestOptions options)? addPlaylistTrackAnswer;
  Future<ResponseBody> Function(RequestOptions options)?
  removePlaylistTrackAnswer;

  /// The queues of the events, by id of the event. The seed event has its three songs; an
  /// event that is in [events] and not here has an empty queue. A test changes it.
  late Map<String, List<Map<String, Object?>>> queues = {
    '1e684429-2d40-4da5-8f23-37ad4b691cf7': seedQueue(),
  };

  /// How many times `GET events/{id}/` and `GET events/{id}/queue/` were called.
  int roomCalls = 0;
  int queueCalls = 0;

  /// What `GET events/{id}/playback/` answers for each event ([playbackRow]). An event that is in [events]
  /// and not here is a room that is live and has nothing to play yet. A test changes it.
  Map<String, Map<String, Object?>> playbacks = {};

  /// How many times `GET events/{id}/playback/` was called.
  int playbackCalls = 0;

  /// Changes how `GET events/{id}/playback/` answers (to make it fail or wait).
  Future<ResponseBody> Function(RequestOptions options)? playbackAnswer;

  /// Change how `GET events/{id}/` and `GET events/{id}/queue/` answer (to make them slow
  /// or to make them fail).
  Future<ResponseBody> Function(RequestOptions options)? roomAnswer;
  Future<ResponseBody> Function(RequestOptions options)? queueAnswer;

  /// The votes that `POST events/{id}/tracks/{rowId}/vote/` received, in order: the body,
  /// with `event` and `row` (the two ids of the address). Like the real backend it keeps
  /// the vote of the user in [queues] (`my_vote`, `score`): the same value again takes the
  /// vote back, the other value switches it; a room with the location license answers
  /// 403 without a position or outside its radius; 404 for a song that is not there.
  final List<Map<String, Object?>> votes = [];

  /// Changes how the vote answers (to make it slow, to refuse it or to make it fail).
  Future<ResponseBody> Function(RequestOptions options)? voteAnswer;

  /// The bodies that `POST events/` received, in order (a new room of the Create Room
  /// flow). Like the real backend it answers 201 with the new event (it takes the
  /// values of the body and adds the event to [events]), 400 for a blank title, and
  /// 401 without a good token.
  final List<Map<String, Object?>> createdEvents = [];

  /// Changes how `POST events/` answers (to make it slow or to make it fail).
  Future<ResponseBody> Function(RequestOptions options)? createEventAnswer;

  /// The other users that `GET users/search/` can find (by name; never the user
  /// who is logged in). A test changes it.
  List<Map<String, Object?>> people = samplePeople();

  /// The friends-only text of each person, by id: only a friend gets it.
  Map<String, String> friendsOnlyBios = {
    'u-bob': 'Playing bass at weekend jams',
    'u-dina': 'Call me anytime',
    'u-cara': 'Crate-digging on Sundays',
  };

  /// The ids that `GET users/{id}/` received, in order.
  final List<String> profilesRead = [];

  /// Changes how `GET users/{id}/` answers (to make it slow or to fail).
  Future<ResponseBody> Function(RequestOptions options)? userAnswer;

  /// The songs that `GET music/search/` can find (by a part of the title or of the
  /// artist, whatever the case). A test changes it.
  List<Map<String, Object?>> tracks = sampleTrackRows();

  /// What `GET music/search/` received, in order, as `q=daft punk limit=20`.
  final List<String> musicSearches = [];

  /// Changes how `GET music/search/` answers (to make it slow or to fail).
  Future<ResponseBody> Function(RequestOptions options)? musicAnswer;

  /// The songs that `POST events/{id}/tracks/` received, in order: what the app sent
  /// (`track_id`, `title`...) and the id of the event as `event`.
  final List<Map<String, Object?>> suggestions = [];

  /// Changes how `POST events/{id}/tracks/` answers (to make it slow or to fail).
  Future<ResponseBody> Function(RequestOptions options)? suggestAnswer;

  /// The people that `POST events/{id}/invite/` received, in order: `{user_id, event}`.
  final List<Map<String, Object?>> invites = [];

  /// Changes how `POST events/{id}/invite/` answers (to make it slow or to fail).
  Future<ResponseBody> Function(RequestOptions options)? inviteAnswer;

  /// The texts that `GET users/search/?q=` received, in order.
  final List<String> searches = [];

  /// Changes how `GET users/search/` answers (to make it slow or to fail).
  Future<ResponseBody> Function(RequestOptions options)? searchAnswer;

  /// The ids that the user asked to be friends, in order (`POST users/friendships/`).
  final List<String> requestsSent = [];

  /// Changes how `POST users/friendships/` answers (to make it slow or to fail).
  Future<ResponseBody> Function(RequestOptions options)? sendAnswer;

  /// The number of the next request that the user sends: `f-new-1`...
  int _nextRequest = 1;

  /// The answers that the user gave to requests, as `accept f-3` or `reject f-3`.
  final List<String> answers = [];

  /// Changes how `POST users/friendships/{id}/accept|reject/` answers.
  Future<ResponseBody> Function(RequestOptions options)? answerAnswer;

  /// What `PATCH users/me/` received (the body), in order.
  final List<Map<Object?, Object?>> patchBodies = [];

  /// The offers that `POST users/me/plan/` received (bonus VI.3), in order (`'PREMIUM'`). A good call
  /// puts the offer in [profile] (`plan`) and answers 200 with the profile.
  ///
  /// **The offer of the fake user:** the default profile has no `plan` at all (an older backend: nothing
  /// is gated, as before the offers). With `profile['plan'] = 'FREE'` the fake refuses, like the real
  /// backend, the two things that only Premium can do: *Only invited people can edit* (the license) and
  /// making a friend an editor; the refusal is a 403 `{"error": ..., "code": "premium_required"}`.
  final List<String> planCalls = [];

  /// Changes how `POST users/me/plan/` answers (to make it slow or to make it fail).
  Future<ResponseBody> Function(RequestOptions options)? planAnswer;

  bool get _isFree => profile['plan'] == 'FREE';

  ResponseBody _premiumRequired(String message) => jsonAnswer(
    jsonEncode({'error': message, 'code': 'premium_required'}),
    403,
  );

  /// Changes how `PATCH users/me/` answers (to make it slow or to make it fail).
  Future<ResponseBody> Function(RequestOptions options)? patchAnswer;

  /// The photos that `PUT users/me/avatar/` received (mini phase 8.2): the name of each
  /// file and its length, in order (`'me.jpg 3'`). `DELETE users/me/avatar/` adds `'removed'`.
  final List<String> photoCalls = [];

  /// Changes how `PUT` and `DELETE users/me/avatar/` answer (to make it slow or to make it
  /// fail).
  Future<ResponseBody> Function(RequestOptions options)? photoAnswer;

  /// The devices of the user, as `GET devices/` answers them (mini phase 7.4). `POST
  /// devices/` adds this device or changes it, and the calls of a device change it: a
  /// small backend in memory.
  List<Map<String, Object?>> devices = [];

  /// How many times `GET devices/` was called.
  int devicesCalls = 0;

  /// The number of the last device that `POST devices/` made (a new device gets a new
  /// id, like in the real backend).
  int _deviceNumber = 0;

  /// Changes how `GET devices/` answers (to make it slow or to make it fail).
  Future<ResponseBody> Function(RequestOptions options)? devicesAnswer;

  /// What `POST devices/` received (the bodies), in order.
  final List<Map<Object?, Object?>> registerBodies = [];

  /// Changes how `POST devices/` answers.
  Future<ResponseBody> Function(RequestOptions options)? registerAnswer;

  /// Every call that changed a device (give, revoke, remove), as `METHOD path`.
  final List<String> deviceChanges = [];

  /// Changes how a change of a device answers.
  Future<ResponseBody> Function(RequestOptions options)? deviceChangeAnswer;

  /// What `GET devices/shared-with-me/` answers (7.5). A test changes it.
  List<Map<String, Object?>> sharedDevices = [];

  /// How many times `GET devices/shared-with-me/` was called.
  int sharedCalls = 0;

  /// Changes how `GET devices/shared-with-me/` answers.
  Future<ResponseBody> Function(RequestOptions options)? sharedAnswer;

  /// The commands that arrived: `{'device': id, ...the body}`, in order.
  final List<Map<Object?, Object?>> commands = [];

  /// Changes how a command answers.
  Future<ResponseBody> Function(RequestOptions options)? commandAnswer;

  /// The name, the picture and the Premium mark of an accepted friend of the user, or `null`.
  Map<String, Object?>? _friendById(String id) {
    for (final row in friendships) {
      if (row['status'] != 'ACCEPTED') continue;
      if (row['sender'] == id && row['receiver'] == profile['id']) {
        return {
          'name': row['sender_name'],
          'avatar': row['sender_avatar'],
          'premium': row['sender_is_premium'],
        };
      }
      if (row['receiver'] == id && row['sender'] == profile['id']) {
        return {
          'name': row['receiver_name'],
          'avatar': row['receiver_avatar'],
          'premium': row['receiver_is_premium'],
        };
      }
    }
    return null;
  }

  /// Every call that arrived, as text, in order:
  /// `GET things/ Bearer access-1`.
  final List<String> log = [];

  /// The social accounts linked to the user (`linked_accounts` of `GET auth/me/` and of a link):
  /// `{provider, email}` each. A link with the login (`POST auth/social/`) adds one.
  List<Map<String, Object?>> linkedAccounts = [];

  /// How many times `GET auth/me/` was asked (with a good login).
  int meCalls = 0;

  /// The bodies of the links (`POST auth/social/` **with** the login), in order.
  final List<Map<Object?, Object?>> linkBodies = [];

  /// An answer for a link, instead of the normal one (a test of a failure, or of a slow link).
  Future<ResponseBody> Function(RequestOptions options)? linkAnswer;

  /// The user as `auth/me/` and a link give it, with the linked accounts.
  Map<String, Object?> _me() => {
    'id': profile['id'],
    'email': profile['email'],
    'display_name': profile['display_name'],
    'avatar_url': profile['avatar_url'],
    'is_email_verified': true,
    'linked_providers': ({
      for (final account in linkedAccounts) account['provider'],
    }.toList()..sort((a, b) => '$a'.compareTo('$b'))),
    'linked_accounts': [
      for (final account in linkedAccounts)
        {'provider': account['provider'], 'email': account['email']},
    ],
  };

  late final FakeHttpAdapter adapter = FakeHttpAdapter(_answer);

  /// The name and the picture of a person that the fake knows: the user, and the people of
  /// [friendships]. `null` for anybody else.
  Map<String, Object?>? _personById(String id) {
    if ('${profile['id']}' == id) {
      return {'name': profile['display_name'], 'avatar': profile['avatar_url']};
    }
    for (final row in friendships) {
      if (row['sender'] == id) {
        return {'name': row['sender_name'], 'avatar': row['sender_avatar']};
      }
      if (row['receiver'] == id) {
        return {'name': row['receiver_name'], 'avatar': row['receiver_avatar']};
      }
    }
    return null;
  }

  /// The answer of the backend to a call without a good access token.
  ResponseBody _tokenNotValid() => jsonAnswer(
    '{"detail": "Given token not valid for any token type", '
    '"code": "token_not_valid"}',
    401,
  );

  Future<ResponseBody> _answer(RequestOptions options) async {
    final token = options.headers['Authorization'];
    log.add('${options.method} ${options.path} ${token ?? '-'}');

    if (options.path == 'auth/refresh/') {
      refreshCalls++;
      // The refresh takes a moment, so calls that fail together meet it.
      await Future<void>.delayed(const Duration(milliseconds: 30));
      if (refreshAnswer != null) return refreshAnswer!(options);
      final data = options.data as Map;
      if (data['refresh'] != validRefresh) {
        return jsonAnswer(
          '{"detail": "Token is blacklisted", "code": "token_not_valid"}',
          401,
        );
      }
      final number = _next++;
      validAccess = 'access-$number';
      validRefresh = 'refresh-$number';
      return jsonAnswer(
        '{"access": "$validAccess", "refresh": "$validRefresh"}',
        200,
      );
    }

    // The user who is logged in, with the linked accounts (subject V.1).
    if (options.path == 'auth/me/' &&
        options.method == 'GET' &&
        token == 'Bearer $validAccess') {
      meCalls++;
      return jsonAnswer(jsonEncode(_me()), 200);
    }

    // A link: the social call **with** the login links the account to the user (without the login it
    // would be a log in, which this fake does not do). A dev token gives the email of its account.
    if (options.path == 'auth/social/' && token == 'Bearer $validAccess') {
      final data = options.data as Map;
      linkBodies.add(data);
      if (linkAnswer != null) return linkAnswer!(options);
      final text = '${data['token']}';
      final email = text.contains(':')
          ? text.substring(text.indexOf(':') + 1)
          : 'google.user@gmail.com';
      if (!linkedAccounts.any((account) => account['email'] == email)) {
        linkedAccounts = [
          ...linkedAccounts,
          {'provider': data['provider'], 'email': email},
        ];
      }
      return jsonAnswer(
        jsonEncode({
          'message': 'Google account linked successfully.',
          'user': _me(),
        }),
        200,
      );
    }

    // Log out: it needs a good access token, and it blocks the refresh token
    // (only the one that is good now; another one is refused, like for real).
    if (options.path == 'auth/logout/') {
      if (token != 'Bearer $validAccess') {
        return jsonAnswer(
          '{"detail": "Given token not valid for any token type", '
          '"code": "token_not_valid"}',
          401,
        );
      }
      final refresh = (options.data as Map)['refresh'];
      logoutBodies.add(refresh);
      if (refresh != validRefresh) {
        return jsonAnswer(
          '{"error": "Invalid or expired refresh token."}',
          400,
        );
      }
      validRefresh = '(blocked by the log out)';
      return jsonAnswer('{"message": "Logged out successfully."}', 200);
    }

    // The profile of the user: it needs a good access token.
    if (options.path == 'users/me/' && options.method == 'GET') {
      profileCalls++;
      if (profileAnswer != null) return profileAnswer!(options);
      if (token != 'Bearer $validAccess') {
        return jsonAnswer(
          '{"detail": "Given token not valid for any token type", '
          '"code": "token_not_valid"}',
          401,
        );
      }
      return jsonAnswer(jsonEncode(profile), 200);
    }

    // The friendships of the user: a plain list, all the statuses, a good access
    // token needed.
    if (options.path == 'users/friendships/' && options.method == 'GET') {
      friendshipsCalls++;
      if (friendshipsAnswer != null) return friendshipsAnswer!(options);
      if (token != 'Bearer $validAccess') {
        return jsonAnswer(
          '{"detail": "Given token not valid for any token type", '
          '"code": "token_not_valid"}',
          401,
        );
      }
      return jsonAnswer(jsonEncode(friendships), 200);
    }

    // The events of the user and the invitations: plain lists, a good access token
    // needed.
    if ((options.path == 'events/' || options.path == 'events/invitations/') &&
        options.method == 'GET') {
      final isList = options.path == 'events/';
      if (isList) {
        eventsCalls++;
      } else {
        invitationsCalls++;
      }
      final custom = isList ? eventsAnswer : invitationsAnswer;
      if (custom != null) return custom(options);
      if (token != 'Bearer $validAccess') {
        return jsonAnswer(
          '{"detail": "Given token not valid for any token type", '
          '"code": "token_not_valid"}',
          401,
        );
      }
      return jsonAnswer(jsonEncode(isList ? events : invitations), 200);
    }

    // The playlists of the user: a plain list, a good access token needed.
    if (options.path == 'playlists/' && options.method == 'GET') {
      playlistsCalls++;
      if (playlistsAnswer != null) return playlistsAnswer!(options);
      if (token != 'Bearer $validAccess') {
        return jsonAnswer(
          '{"detail": "Given token not valid for any token type", '
          '"code": "token_not_valid"}',
          401,
        );
      }
      return jsonAnswer(jsonEncode(playlists), 200);
    }

    // One playlist and its people: `GET playlists/{id}/` and `GET playlists/{id}/members/`.
    // Like the real backend, an id that is not in [playlists] is a 404.
    final playlistPath = RegExp(r'^playlists/([^/]+)/(members/)?$')
        .firstMatch(options.path);
    if (playlistPath != null && options.method == 'GET') {
      final isMembers = playlistPath.group(2) != null;
      if (isMembers) {
        playlistMembersCalls++;
        final custom = playlistMembersAnswer;
        if (custom != null) return custom(options);
      } else {
        playlistDetailCalls++;
        final custom = playlistDetailAnswer;
        if (custom != null) return custom(options);
      }
      if (token != 'Bearer $validAccess') {
        return jsonAnswer(
          '{"detail": "Given token not valid for any token type", '
          '"code": "token_not_valid"}',
          401,
        );
      }
      final id = playlistPath.group(1)!;
      final found = playlists.where((row) => row['id'] == id).toList();
      if (found.isEmpty) {
        return jsonAnswer(
          '{"detail": "No Playlist matches the given query."}',
          404,
        );
      }
      if (!isMembers) return jsonAnswer(jsonEncode(found.first), 200);
      final people =
          playlistMembers[id] ??
          [
            samplePlaylistMember(
              user: '${found.first['creator']}',
              userName: '${found.first['creator_name']}',
            ),
          ];
      return jsonAnswer(jsonEncode(people), 200);
    }

    // A move saved: `PUT playlists/{id}/reorder/` (see [reorders]).
    final reorderPath = RegExp(r'^playlists/([^/]+)/reorder/$')
        .firstMatch(options.path);
    if (reorderPath != null && options.method == 'PUT') {
      final id = reorderPath.group(1)!;
      final body = Map<String, Object?>.of(
        options.data as Map<String, Object?>,
      );
      reorders.add(body);
      final hold = holdReorders;
      if (hold != null) await hold;
      final custom = reorderAnswer;
      if (custom != null) return custom(options);
      if (token != 'Bearer $validAccess') {
        return jsonAnswer(
          '{"detail": "Given token not valid for any token type", '
          '"code": "token_not_valid"}',
          401,
        );
      }
      final found = playlists.where((row) => row['id'] == id).toList();
      if (found.isEmpty) {
        return jsonAnswer(
          '{"detail": "No Playlist matches the given query."}',
          404,
        );
      }
      final playlist = found.first;
      final role = playlist['my_role'];
      if (playlist['requires_license'] == true &&
          role != 'OWNER' &&
          role != 'EDITOR') {
        return jsonAnswer(
          '{"error": "You do not have editor permissions for this licensed '
          'playlist."}',
          403,
        );
      }
      final version = playlist['version'] as int;
      if (body['expected_version'] != version) {
        return jsonAnswer(
          jsonEncode({
            'error':
                'Concurrent modification detected! Your version: '
                '${body['expected_version']}, Server version: $version. '
                'Resyncing.',
            'conflict': true,
            'current_server_version': version,
          }),
          409,
        );
      }
      final tracks = [
        for (final row in playlist['tracks'] as List)
          row as Map<String, Object?>,
      ];
      final index = tracks.indexWhere((row) => row['id'] == body['track_id']);
      if (index < 0) {
        return jsonAnswer(
          '{"detail": "No PlaylistTrack matches the given query."}',
          404,
        );
      }
      final previous = (body['prev_position'] as num?)?.toDouble();
      final next = (body['next_position'] as num?)?.toDouble();
      final position = previous != null && next != null
          ? (previous + next) / 2
          : previous != null
          ? previous + 1000
          : next != null
          ? next / 2
          : 1000.0;
      tracks[index] = {...tracks[index], 'position': position};
      tracks.sort(
        (a, b) => (a['position'] as num).compareTo(b['position'] as num),
      );
      playlists = [
        for (final row in playlists)
          if (row['id'] == id)
            {...row, 'tracks': tracks, 'version': version + 1}
          else
            row,
      ];
      return jsonAnswer(
        jsonEncode({
          'message': 'Track reordered successfully.',
          'new_version': version + 1,
          'new_position': position,
        }),
        200,
      );
    }

    // A song added to a playlist: `POST playlists/{id}/tracks/`. A song taken out of it:
    // `DELETE playlists/{id}/tracks/{rowId}/`.
    final trackPath = RegExp(r'^playlists/([^/]+)/tracks/(?:([^/]+)/)?$')
        .firstMatch(options.path);
    if (trackPath != null &&
        (options.method == 'POST' || options.method == 'DELETE')) {
      final isAdd = options.method == 'POST';
      final id = trackPath.group(1)!;
      if (isAdd) {
        addedPlaylistTracks.add(
          Map<String, Object?>.of(options.data as Map<String, Object?>),
        );
      } else {
        removedPlaylistTracks.add(trackPath.group(2)!);
      }
      final custom = isAdd ? addPlaylistTrackAnswer : removePlaylistTrackAnswer;
      if (custom != null) return custom(options);
      if (token != 'Bearer $validAccess') {
        return jsonAnswer(
          '{"detail": "Given token not valid for any token type", '
          '"code": "token_not_valid"}',
          401,
        );
      }
      final found = playlists.where((row) => row['id'] == id).toList();
      if (found.isEmpty) {
        return jsonAnswer(
          '{"detail": "No Playlist matches the given query."}',
          404,
        );
      }
      final playlist = found.first;
      final role = playlist['my_role'];
      if (playlist['requires_license'] == true &&
          role != 'OWNER' &&
          role != 'EDITOR') {
        return jsonAnswer(
          '{"error": "You do not have editor permissions for this licensed '
          'playlist."}',
          403,
        );
      }
      final tracks = [
        for (final row in playlist['tracks'] as List)
          row as Map<String, Object?>,
      ];
      late final Map<String, Object?> answer;
      final int status;
      if (isAdd) {
        final body = options.data as Map<String, Object?>;
        final last = tracks.isEmpty
            ? 0.0
            : tracks
                  .map((row) => row['position'] as double)
                  .reduce((a, b) => a > b ? a : b);
        answer = samplePlaylistTrack(
          id: 'added-${addedPlaylistTracks.length}',
          trackId: '${body['track_id']}',
          title: '${body['title']}',
          artist: '${body['artist']}',
          art: body['album_art_url'] as String?,
          preview: body['preview_audio_url'] as String?,
          duration: (body['duration_sec'] as num?)?.toInt() ?? 0,
          position: last + 1000.0,
          addedBy: '${profile['id']}',
          addedByName: '${profile['display_name']}',
          addedAt: addedPlaylistTrackAt,
        );
        tracks.add(answer);
        status = 201;
      } else {
        final rowId = trackPath.group(2)!;
        if (!tracks.any((row) => row['id'] == rowId)) {
          return jsonAnswer(
            '{"detail": "No PlaylistTrack matches the given query."}',
            404,
          );
        }
        tracks.removeWhere((row) => row['id'] == rowId);
        answer = {'message': 'Track removed from playlist.'};
        status = 200;
      }
      playlists = [
        for (final row in playlists)
          if (row['id'] == id)
            {...row, 'tracks': tracks, 'tracks_count': tracks.length}
          else
            row,
      ];
      return jsonAnswer(jsonEncode(answer), status);
    }

    // A person of a playlist: `PATCH` changes the role, `DELETE` takes them out.
    final memberPath = RegExp(r'^playlists/([^/]+)/members/([^/]+)/$')
        .firstMatch(options.path);
    if (memberPath != null &&
        (options.method == 'PATCH' || options.method == 'DELETE')) {
      final id = memberPath.group(1)!;
      final userId = memberPath.group(2)!;
      final isChange = options.method == 'PATCH';
      final body = isChange
          ? Map<String, Object?>.of(options.data as Map<String, Object?>)
          : const <String, Object?>{};
      if (isChange) {
        changedRoles.add({'user': userId, ...body});
      } else {
        removedMembers.add(userId);
      }
      final custom = isChange ? changeRoleAnswer : removeMemberAnswer;
      if (custom != null) return custom(options);
      if (token != 'Bearer $validAccess') {
        return jsonAnswer(
          '{"detail": "Given token not valid for any token type", '
          '"code": "token_not_valid"}',
          401,
        );
      }
      final found = playlists.where((row) => row['id'] == id).toList();
      if (found.isEmpty) {
        return jsonAnswer(
          '{"detail": "No Playlist matches the given query."}',
          404,
        );
      }
      final playlist = found.first;
      final iAmCreator = playlist['my_role'] == 'OWNER';
      final people = [
        ...(playlistMembers[id] ??
            [
              samplePlaylistMember(
                user: '${playlist['creator']}',
                userName: '${playlist['creator_name']}',
              ),
            ]),
      ];
      final index = people.indexWhere((row) => row['user'] == userId);
      final targetIsOwner = '${playlist['creator']}' == userId;
      if (isChange) {
        if (!iAmCreator) {
          return jsonAnswer(
            '{"error": "Only the playlist creator can change roles."}',
            403,
          );
        }
        if (body['role'] != 'EDITOR' && body['role'] != 'VIEWER') {
          return jsonAnswer(
            '{"role": ["\\"${body['role']}\\" is not a valid choice."]}',
            400,
          );
        }
        if (targetIsOwner) {
          return jsonAnswer(
            '{"error": "The role of the owner cannot be changed."}',
            400,
          );
        }
        if (index < 0) {
          return jsonAnswer(
            '{"detail": "No PlaylistMember matches the given query."}',
            404,
          );
        }
        if (_isFree &&
            body['role'] == 'EDITOR' &&
            people[index]['role'] != 'EDITOR') {
          return _premiumRequired(
            'Only Premium members can make a friend an editor. A viewer can '
            'be added on the Free plan.',
          );
        }
        people[index] = {...people[index], 'role': body['role']};
        playlistMembers = {...playlistMembers, id: people};
        return jsonAnswer(jsonEncode(people[index]), 200);
      }
      final leaving = '${profile['id']}' == userId;
      if (!iAmCreator && !leaving) {
        return jsonAnswer(
          '{"error": "Only the playlist creator can remove other members."}',
          403,
        );
      }
      if (targetIsOwner) {
        return jsonAnswer(
          '{"error": "The owner cannot be removed from the playlist."}',
          400,
        );
      }
      if (index < 0) {
        return jsonAnswer(
          '{"detail": "No PlaylistMember matches the given query."}',
          404,
        );
      }
      final name = people[index]['user_name'];
      people.removeAt(index);
      playlistMembers = {...playlistMembers, id: people};
      playlists = [
        for (final row in playlists)
          if (row['id'] == id)
            {...row, 'members_count': people.length}
          else
            row,
      ];
      return jsonAnswer(
        jsonEncode({
          'message': leaving
              ? 'You left the playlist.'
              : '$name removed from the playlist.',
        }),
        200,
      );
    }

    // Somebody invited: `POST playlists/{id}/members/` (see [invitedMembers]).
    final inviteMemberPath = RegExp(r'^playlists/([^/]+)/members/$')
        .firstMatch(options.path);
    if (inviteMemberPath != null && options.method == 'POST') {
      final id = inviteMemberPath.group(1)!;
      final body = Map<String, Object?>.of(
        options.data as Map<String, Object?>,
      );
      invitedMembers.add({...body, 'playlist': id});
      final custom = inviteMemberAnswer;
      if (custom != null) return custom(options);
      if (token != 'Bearer $validAccess') {
        return jsonAnswer(
          '{"detail": "Given token not valid for any token type", '
          '"code": "token_not_valid"}',
          401,
        );
      }
      final found = playlists.where((row) => row['id'] == id).toList();
      if (found.isEmpty) {
        return jsonAnswer(
          '{"detail": "No Playlist matches the given query."}',
          404,
        );
      }
      final playlist = found.first;
      if (playlist['my_role'] != 'OWNER') {
        return jsonAnswer(
          '{"error": "Only the playlist creator can invite members."}',
          403,
        );
      }
      final userId = body['user_id'];
      final role = body['role'];
      if (userId == null) {
        return jsonAnswer('{"user_id": ["This field is required."]}', 400);
      }
      if (role != 'EDITOR' && role != 'VIEWER') {
        return jsonAnswer(
          '{"role": ["\\"$role\\" is not a valid choice."]}',
          400,
        );
      }
      if ('${playlist['creator']}' == userId) {
        return jsonAnswer(
          '{"error": "The owner is already in the playlist."}',
          400,
        );
      }
      final person = _personById('$userId');
      if (person == null) {
        return jsonAnswer(
          '{"detail": "No User matches the given query."}',
          404,
        );
      }
      final people = [
        ...(playlistMembers[id] ??
            [
              samplePlaylistMember(
                user: '${playlist['creator']}',
                userName: '${playlist['creator_name']}',
              ),
            ]),
      ];
      final index = people.indexWhere((row) => row['user'] == userId);
      if (_isFree &&
          role == 'EDITOR' &&
          (index < 0 || people[index]['role'] != 'EDITOR')) {
        return _premiumRequired(
          'Only Premium members can make a friend an editor. A viewer can '
          'be added on the Free plan.',
        );
      }
      if (index >= 0) {
        people[index] = {...people[index], 'role': role};
      } else {
        people.add(
          samplePlaylistMember(
            id: 'row-$userId',
            user: '$userId',
            userName: '${person['name']}',
            avatar: person['avatar'] as String?,
            role: '$role',
            joinedAt: DateTime.utc(
              2026,
              10,
              27,
              12,
            ).add(Duration(minutes: people.length)).toIso8601String(),
          ),
        );
      }
      const rank = {'OWNER': 0, 'EDITOR': 1, 'VIEWER': 2};
      people.sort((a, b) {
        final byRole = rank['${a['role']}']!.compareTo(rank['${b['role']}']!);
        return byRole != 0
            ? byRole
            : '${a['joined_at']}'.compareTo('${b['joined_at']}');
      });
      playlistMembers = {...playlistMembers, id: people};
      playlists = [
        for (final row in playlists)
          if (row['id'] == id)
            {...row, 'members_count': people.length}
          else
            row,
      ];
      return jsonAnswer(
        jsonEncode({
          'message': '${person['name']} added to playlist with role $role.',
        }),
        200,
      );
    }

    // New settings: `PATCH playlists/{id}/` (see [patchedPlaylists]).
    final patchPath = RegExp(r'^playlists/([^/]+)/$').firstMatch(options.path);
    if (patchPath != null && options.method == 'PATCH') {
      final id = patchPath.group(1)!;
      final body = Map<String, Object?>.of(
        options.data as Map<String, Object?>,
      );
      patchedPlaylists.add(body);
      final custom = patchPlaylistAnswer;
      if (custom != null) return custom(options);
      if (token != 'Bearer $validAccess') {
        return jsonAnswer(
          '{"detail": "Given token not valid for any token type", '
          '"code": "token_not_valid"}',
          401,
        );
      }
      final found = playlists.where((row) => row['id'] == id).toList();
      if (found.isEmpty) {
        return jsonAnswer(
          '{"detail": "No Playlist matches the given query."}',
          404,
        );
      }
      if (found.first['my_role'] != 'OWNER') {
        return jsonAnswer(
          '{"detail": "Only the playlist creator can change this playlist."}',
          403,
        );
      }
      if (body.containsKey('title')) {
        final title = '${body['title']}';
        if (title.trim().isEmpty) {
          return jsonAnswer('{"title": ["This field may not be blank."]}', 400);
        }
        if (title.length > 200) {
          return jsonAnswer(
            '{"title": ["Ensure this field has no more than 200 '
            'characters."]}',
            400,
          );
        }
      }
      if (_isFree &&
          body['requires_license'] == true &&
          found.first['requires_license'] != true) {
        return _premiumRequired(
          'Only Premium members can limit editing to invited people.',
        );
      }
      final changed = {
        ...found.first,
        for (final key in const [
          'title',
          'description',
          'is_public',
          'requires_license',
        ])
          if (body.containsKey(key)) key: body[key],
        'updated_at': patchedPlaylistAt,
      };
      playlists = [
        for (final row in playlists)
          if (row['id'] == id) changed else row,
      ];
      return jsonAnswer(jsonEncode(changed), 200);
    }

    // A new playlist: `POST playlists/`, a good access token needed.
    if (options.path == 'playlists/' && options.method == 'POST') {
      createdPlaylists.add(
        Map<String, Object?>.of(options.data as Map<String, Object?>),
      );
      if (createPlaylistAnswer != null) return createPlaylistAnswer!(options);
      if (token != 'Bearer $validAccess') {
        return jsonAnswer(
          '{"detail": "Given token not valid for any token type", '
          '"code": "token_not_valid"}',
          401,
        );
      }
      final body = options.data as Map<String, Object?>;
      final title = '${body['title'] ?? ''}';
      if (title.trim().isEmpty) {
        return jsonAnswer('{"title": ["This field may not be blank."]}', 400);
      }
      if (title.length > 200) {
        return jsonAnswer(
          '{"title": ["Ensure this field has no more than 200 characters."]}',
          400,
        );
      }
      if (_isFree && body['requires_license'] == true) {
        return _premiumRequired(
          'Only Premium members can limit editing to invited people.',
        );
      }
      final created = samplePlaylist(
        id: 'new-playlist-${createdPlaylists.length}',
        title: title,
        description: body['description'] as String?,
        creator: '${profile['id']}',
        creatorName: '${profile['display_name']}',
        isPublic: body['is_public'] != false,
        requiresLicense: body['requires_license'] == true,
        myRole: 'OWNER',
        members: 1,
        tracks: [],
        createdAt: '2026-10-27T12:00:00Z',
        updatedAt: '2026-10-27T12:00:00Z',
      );
      playlists = [created, ...playlists];
      return jsonAnswer(jsonEncode(created), 201);
    }

    // A vote: `POST events/{id}/tracks/{rowId}/vote/`.
    final votePath = RegExp(r'^events/([^/]+)/tracks/([^/]+)/vote/$')
        .firstMatch(options.path);
    if (votePath != null && options.method == 'POST') {
      final eventId = votePath.group(1)!;
      final rowId = votePath.group(2)!;
      final body = Map<String, Object?>.of(
        options.data as Map<String, Object?>,
      );
      votes.add({...body, 'event': eventId, 'row': rowId});
      if (voteAnswer != null) return voteAnswer!(options);
      if (token != 'Bearer $validAccess') {
        return jsonAnswer(
          '{"detail": "Given token not valid for any token type", '
          '"code": "token_not_valid"}',
          401,
        );
      }
      final found = events.where((event) => event['id'] == eventId).toList();
      final queue = queues[eventId] ?? <Map<String, Object?>>[];
      final index = queue.indexWhere((row) => row['id'] == rowId);
      if (found.isEmpty || index < 0) {
        return jsonAnswer('{"detail": "Not found."}', 404);
      }
      final event = found.first;
      if (event['requires_geo_time_license'] == true &&
          event['geo_latitude'] != null &&
          event['geo_longitude'] != null) {
        final lat = (body['latitude'] as num?)?.toDouble();
        final lng = (body['longitude'] as num?)?.toDouble();
        if (lat == null || lng == null) {
          return jsonAnswer(
            jsonEncode({
              'error':
                  'This event requires GPS location to vote. Please enable '
                  'location on your device.',
            }),
            403,
          );
        }
        final radius = (event['geo_radius_meters'] as num?)?.toDouble() ?? 200;
        final away = distanceInMeters(
          lat,
          lng,
          (event['geo_latitude']! as num).toDouble(),
          (event['geo_longitude']! as num).toDouble(),
        );
        if (away > radius) {
          return jsonAnswer(
            jsonEncode({
              'error':
                  'You are outside the event perimeter (${away.toInt()}m away, '
                  'max allowed ${radius.toInt()}m).',
            }),
            403,
          );
        }
      }
      final value = (body['value'] as num).toInt();
      final row = Map<String, Object?>.of(queue[index]);
      final mine = (row['my_vote'] as num?)?.toInt() ?? 0;
      final score = (row['score'] as num?)?.toInt() ?? 0;
      final int newVote;
      final int newScore;
      if (mine == value) {
        newVote = 0;
        newScore = score - value;
      } else if (mine == 0) {
        newVote = value;
        newScore = score + value;
      } else {
        newVote = value;
        newScore = score + value * 2;
      }
      row['my_vote'] = newVote;
      row['score'] = newScore;
      final changed = [...queue]..[index] = row;
      // Ranked like the backend: the highest score first, the older first when equal.
      final indexed = [for (var i = 0; i < changed.length; i++) (i, changed[i])]
        ..sort((a, b) {
          final byScore = ((b.$2['score']! as num).toInt()).compareTo(
            (a.$2['score']! as num).toInt(),
          );
          if (byScore != 0) return byScore;
          final byTime = '${a.$2['added_at']}'.compareTo('${b.$2['added_at']}');
          return byTime != 0 ? byTime : a.$1.compareTo(b.$1);
        });
      queues[eventId] = [for (final entry in indexed) entry.$2];
      return jsonAnswer(
        jsonEncode({
          'track_id': rowId,
          'new_score': newScore,
          'my_vote': newVote,
        }),
        200,
      );
    }

    // One event and its queue: `GET events/{id}/` and `GET events/{id}/queue/`. Like the
    // real backend, an id that is not in [events] is a 404.
    final roomPath = RegExp(r'^events/([^/]+)/(queue/)?$')
        .firstMatch(options.path);
    if (roomPath != null &&
        roomPath.group(1) != 'invitations' &&
        options.method == 'GET') {
      final isQueue = roomPath.group(2) != null;
      final id = roomPath.group(1)!;
      if (isQueue) {
        queueCalls++;
      } else {
        roomCalls++;
      }
      final custom = isQueue ? queueAnswer : roomAnswer;
      if (custom != null) return custom(options);
      if (token != 'Bearer $validAccess') {
        return jsonAnswer(
          '{"detail": "Given token not valid for any token type", '
          '"code": "token_not_valid"}',
          401,
        );
      }
      final found = events.where((event) => event['id'] == id).toList();
      if (found.isEmpty) {
        return jsonAnswer(
          '{"detail": "No EventRoom matches the given query."}',
          404,
        );
      }
      return jsonAnswer(
        jsonEncode(isQueue ? (queues[id] ?? const []) : found.first),
        200,
      );
    }

    // What plays in the room now: `GET events/{id}/playback/`, the clock of the room (2026-11-18).
    final playbackPath = RegExp(r'^events/([^/]+)/playback/$')
        .firstMatch(options.path);
    if (playbackPath != null && options.method == 'GET') {
      playbackCalls++;
      if (playbackAnswer != null) return playbackAnswer!(options);
      if (token != 'Bearer $validAccess') return _tokenNotValid();
      final id = playbackPath.group(1)!;
      if (!events.any((event) => event['id'] == id)) {
        return jsonAnswer(
          '{"detail": "No EventRoom matches the given query."}',
          404,
        );
      }
      return jsonAnswer(
        jsonEncode(
          playbacks[id] ??
              playbackRow(serverTime: DateTime.now().millisecondsSinceEpoch),
        ),
        200,
      );
    }

    // A song suggested for the queue: `POST events/{id}/tracks/`. Like the real backend:
    // a 404 for an unknown event, a 400 with the fields that are missing, a 400 with
    // `{"error": ...}` for a song that is in the queue already, and a 201 with the new
    // row (score 0, no vote). The row goes to the end of the queue of the event.
    final suggestPath = RegExp(r'^events/([^/]+)/tracks/$')
        .firstMatch(options.path);
    if (suggestPath != null && options.method == 'POST') {
      final eventId = suggestPath.group(1)!;
      final body = Map<String, Object?>.of(
        options.data as Map<String, Object?>,
      );
      suggestions.add({...body, 'event': eventId});
      if (suggestAnswer != null) return suggestAnswer!(options);
      if (token != 'Bearer $validAccess') {
        return jsonAnswer(
          '{"detail": "Given token not valid for any token type", '
          '"code": "token_not_valid"}',
          401,
        );
      }
      if (!events.any((event) => event['id'] == eventId)) {
        return jsonAnswer(
          '{"detail": "No EventRoom matches the given query."}',
          404,
        );
      }
      final missing = [
        for (final field in ['track_id', 'title', 'artist'])
          if ('${body[field] ?? ''}'.isEmpty) field,
      ];
      if (missing.isNotEmpty) {
        return jsonAnswer(
          jsonEncode({
            for (final field in missing) field: ['This field is required.'],
          }),
          400,
        );
      }
      final queue = queues.putIfAbsent(eventId, () => <Map<String, Object?>>[]);
      if (queue.any((row) => row['track_id'] == '${body['track_id']}')) {
        return jsonAnswer(
          '{"error": "Track is already in the queue. You can upvote it!"}',
          400,
        );
      }
      final row = sampleQueueRow(
        id: 'suggested-${queue.length}-${body['track_id']}',
        trackId: '${body['track_id']}',
        title: '${body['title']}',
        artist: '${body['artist']}',
        art: body['album_art_url'] as String?,
        duration: (body['duration_sec'] as num?)?.toInt() ?? 0,
        preview: body['preview_audio_url'] as String?,
        score: 0,
        addedAt: DateTime.now().toUtc().toIso8601String(),
      );
      queue.add(row);
      return jsonAnswer(jsonEncode(row), 201);
    }

    // An invitation: `POST events/{id}/invite/`. Like the real backend: 404 for an event
    // that is not in the list, 403 when the user is not the host (the host is the
    // `creator` of the event), 400 when `user_id` is missing, and 200 with a message.
    final invitePath = RegExp(r'^events/([^/]+)/invite/$')
        .firstMatch(options.path);
    if (invitePath != null && options.method == 'POST') {
      final eventId = invitePath.group(1)!;
      final body = Map<String, Object?>.of(
        options.data as Map<String, Object?>,
      );
      invites.add({...body, 'event': eventId});
      if (inviteAnswer != null) return inviteAnswer!(options);
      if (token != 'Bearer $validAccess') {
        return jsonAnswer(
          '{"detail": "Given token not valid for any token type", '
          '"code": "token_not_valid"}',
          401,
        );
      }
      final found = events.where((event) => event['id'] == eventId).toList();
      if (found.isEmpty) {
        return jsonAnswer(
          '{"detail": "No EventRoom matches the given query."}',
          404,
        );
      }
      if (found.first['creator'] != profile['id']) {
        return jsonAnswer(
          '{"error": "Only the event host can send invites."}',
          403,
        );
      }
      if ('${body['user_id'] ?? ''}'.isEmpty) {
        return jsonAnswer('{"user_id": ["This field is required."]}', 400);
      }
      return jsonAnswer(
        '{"message": "${body['user_id']} has been invited to the event."}',
        200,
      );
    }

    final acceptInvitePath = RegExp(r'^events/([^/]+)/accept-invite/$')
        .firstMatch(options.path);
    if (acceptInvitePath != null && options.method == 'POST') {
      return jsonAnswer('{"message": "Invitation accepted."}', 200);
    }

    final declineInvitePath = RegExp(r'^events/([^/]+)/decline-invite/$')
        .firstMatch(options.path);
    if (declineInvitePath != null && options.method == 'POST') {
      return jsonAnswer('{"message": "Invitation declined."}', 200);
    }

    // A new room: `POST events/`, a good access token needed.
    if (options.path == 'events/' && options.method == 'POST') {
      createdEvents.add(
        Map<String, Object?>.of(options.data as Map<String, Object?>),
      );
      if (createEventAnswer != null) return createEventAnswer!(options);
      if (token != 'Bearer $validAccess') {
        return jsonAnswer(
          '{"detail": "Given token not valid for any token type", '
          '"code": "token_not_valid"}',
          401,
        );
      }
      final body = options.data as Map<String, Object?>;
      final title = '${body['title'] ?? ''}';
      if (title.isEmpty) {
        return jsonAnswer('{"title": ["This field may not be blank."]}', 400);
      }
      final created = sampleEvent(
        id: 'new-event-${createdEvents.length}',
        title: title,
        description: '${body['description'] ?? ''}',
        isPublic: body['is_public'] != false,
        requiresInviteLicense: body['requires_invite_license'] == true,
        requiresGeoTimeLicense: body['requires_geo_time_license'] == true,
        latitude: (body['geo_latitude'] as num?)?.toDouble(),
        longitude: (body['geo_longitude'] as num?)?.toDouble(),
        radius: (body['geo_radius_meters'] as num?)?.toDouble() ?? 200,
        windowStart: body['time_window_start'] as String?,
        windowEnd: body['time_window_end'] as String?,
        tracks: 0,
      );
      events = [created, ...events];
      return jsonAnswer(jsonEncode(created), 201);
    }

    // The search of songs: like the real backend, an empty text gives an empty list,
    // the songs have the text in the title or in the artist, and `limit` cuts the
    // list. A good access token is needed.
    if (options.path == 'music/search/' && options.method == 'GET') {
      final text = '${options.queryParameters['q'] ?? ''}';
      final limit = options.queryParameters['limit'] ?? 20;
      musicSearches.add('q=$text limit=$limit');
      if (musicAnswer != null) return musicAnswer!(options);
      if (token != 'Bearer $validAccess') {
        return jsonAnswer(
          '{"detail": "Given token not valid for any token type", '
          '"code": "token_not_valid"}',
          401,
        );
      }
      final wanted = text.trim().toLowerCase();
      final found = wanted.isEmpty
          ? <Map<String, Object?>>[]
          : [
              for (final track in tracks)
                if ('${track['title']} ${track['artist']}'
                    .toLowerCase()
                    .contains(wanted))
                  track,
            ];
      return jsonAnswer(jsonEncode(found.take(limit as int).toList()), 200);
    }

    // The search of people: the people whose name has the text (the real backend
    // also looks at the email), at most 20, never the user, nobody for an empty
    // text.
    if (options.path == 'users/search/' && options.method == 'GET') {
      final text = '${options.queryParameters['q'] ?? ''}';
      searches.add(text);
      if (searchAnswer != null) return searchAnswer!(options);
      if (token != 'Bearer $validAccess') {
        return jsonAnswer(
          '{"detail": "Given token not valid for any token type", '
          '"code": "token_not_valid"}',
          401,
        );
      }
      final wanted = text.trim().toLowerCase();
      final found = wanted.isEmpty
          ? <Map<String, Object?>>[]
          : [
              for (final person in people)
                if (person['id'] != sampleUserId &&
                    '${person['display_name']}'.toLowerCase().contains(wanted))
                  person,
            ];
      return jsonAnswer(jsonEncode(found.take(20).toList()), 200);
    }

    // The profile of another user (read on 2026-10-24): the public part for
    // everybody, plus `friends_only_bio` for a friend (an ACCEPTED row between the
    // two, whoever sent it). An id that does not exist is a 404.
    final profileMatch = RegExp(r'^users/([^/]+)/$').firstMatch(options.path);
    if (profileMatch != null &&
        options.method == 'GET' &&
        !const [
          'me',
          'search',
          'friendships',
        ].contains(profileMatch.group(1))) {
      // (A server reads the address back: `a%20b` is `a b`.)
      final id = Uri.decodeComponent(profileMatch.group(1)!);
      profilesRead.add(id);
      if (userAnswer != null) return userAnswer!(options);
      if (token != 'Bearer $validAccess') {
        return jsonAnswer(
          '{"detail": "Given token not valid for any token type", '
          '"code": "token_not_valid"}',
          401,
        );
      }
      final person = people.where((p) => p['id'] == id).firstOrNull;
      if (person == null) {
        return jsonAnswer(
          '{"detail": "No User matches the given query."}',
          404,
        );
      }
      final isFriend = friendships.any(
        (row) =>
            row['status'] == 'ACCEPTED' &&
            ((row['sender'] == sampleUserId && row['receiver'] == id) ||
                (row['receiver'] == sampleUserId && row['sender'] == id)),
      );
      return jsonAnswer(
        jsonEncode({
          ...person,
          if (isFriend) 'friends_only_bio': friendsOnlyBios[id] ?? '',
        }),
        200,
      );
    }

    // The user asks a person to be a friend. Like the real backend: the status of
    // the body is ignored (PENDING), a receiver that does not exist is a 400, and
    // a second request to the same person is a crash of the backend (500 with a
    // page of HTML: the gap G21 of plan.md).
    if (options.path == 'users/friendships/' && options.method == 'POST') {
      if (sendAnswer != null) return sendAnswer!(options);
      if (token != 'Bearer $validAccess') {
        return jsonAnswer(
          '{"detail": "Given token not valid for any token type", '
          '"code": "token_not_valid"}',
          401,
        );
      }
      final receiver = (options.data as Map)['receiver'];
      requestsSent.add('$receiver');
      final person = people.where((p) => p['id'] == receiver).firstOrNull;
      if (person == null) {
        return jsonAnswer(
          '{"receiver": ["Invalid pk \\"$receiver\\" - object does not exist."]}',
          400,
        );
      }
      if (friendships.any(
        (row) => row['sender'] == sampleUserId && row['receiver'] == receiver,
      )) {
        return ResponseBody.fromString(
          '<html>IntegrityError</html>',
          500,
          headers: {
            Headers.contentTypeHeader: ['text/html'],
          },
        );
      }
      final row = friendshipRow(
        id: 'f-new-${_nextRequest++}',
        senderId: sampleUserId,
        senderName: '${profile['display_name']}',
        receiverId: '$receiver',
        receiverName: '${person['display_name']}',
        receiverAvatar: person['avatar_url'] as String?,
        receiverPremium: person['is_premium'] == true,
        status: 'PENDING',
      );
      friendships.add(row);
      return jsonAnswer(jsonEncode(row), 201);
    }

    // The user answers a request: `accept` or `reject`. Like the real backend, only
    // the receiver can do it (403), and an unknown row is a 404.
    final answer = RegExp(r'^users/friendships/([^/]+)/(accept|reject)/$')
        .firstMatch(options.path);
    if (answer != null && options.method == 'POST') {
      if (answerAnswer != null) return answerAnswer!(options);
      if (token != 'Bearer $validAccess') {
        return jsonAnswer(
          '{"detail": "Given token not valid for any token type", '
          '"code": "token_not_valid"}',
          401,
        );
      }
      final id = answer.group(1)!;
      final action = answer.group(2)!;
      answers.add('$action $id');
      final row = friendships.where((row) => row['id'] == id).firstOrNull;
      if (row == null) {
        return jsonAnswer(
          '{"detail": "No Friendship matches the given query."}',
          404,
        );
      }
      if (row['receiver'] != sampleUserId) {
        return jsonAnswer(
          '{"error": "Only the recipient can $action a friend request."}',
          403,
        );
      }
      row['status'] = action == 'accept' ? 'ACCEPTED' : 'REJECTED';
      return jsonAnswer(
        action == 'accept'
            ? jsonEncode({
                'message': 'Friend request accepted.',
                'friendship': row,
              })
            : '{"message": "Friend request rejected."}',
        200,
      );
    }

    // Save the profile: it needs a good access token. The rules are the ones of
    // the real backend (checked on 2026-10-23): the email, the id and the date
    // are ignored, and so is the picture address since mini phase 8.8 (only the
    // upload changes the picture), the name must be written (150 characters at
    // most), the texts are free (null is fine), the genres cannot be null (and
    // are not checked more). The answer is the whole profile.
    // The offer of the user (bonus VI.3): `POST users/me/plan/` with `{plan}`.
    if (options.path == 'users/me/plan/' && options.method == 'POST') {
      final requested = (options.data as Map)['plan'];
      planCalls.add('$requested');
      if (planAnswer != null) return planAnswer!(options);
      if (token != 'Bearer $validAccess') {
        return jsonAnswer(
          '{"detail": "Given token not valid for any token type", '
          '"code": "token_not_valid"}',
          401,
        );
      }
      if (requested != 'FREE' && requested != 'PREMIUM') {
        return jsonAnswer(
          '{"plan": ["\\"$requested\\" is not a valid choice."]}',
          400,
        );
      }
      profile = {...profile, 'plan': requested};
      return jsonAnswer(jsonEncode(profile), 200);
    }

    if (options.path == 'users/me/' && options.method == 'PATCH') {
      final body = Map<Object?, Object?>.of(options.data as Map);
      patchBodies.add(body);
      if (patchAnswer != null) return patchAnswer!(options);
      if (token != 'Bearer $validAccess') {
        return jsonAnswer(
          '{"detail": "Given token not valid for any token type", '
          '"code": "token_not_valid"}',
          401,
        );
      }
      final problems = _profileProblems(body);
      if (problems.isNotEmpty) return jsonAnswer(jsonEncode(problems), 400);
      for (final key in const [
        'display_name',
        'public_bio',
        'friends_only_bio',
        'private_notes',
        'music_preferences',
      ]) {
        if (!body.containsKey(key)) continue;
        final value = body[key];
        profile[key] = key == 'display_name'
            ? (value! as String).trim()
            : value;
      }
      return jsonAnswer(jsonEncode(profile), 200);
    }

    // The profile photo (mini phase 8.1): `PUT` takes a form with the file in the field
    // `avatar`, `DELETE` removes the photo. Both need a good access token and answer the whole
    // profile. The real backend looks inside the file; this fake can only look at its name: a
    // file that does not end like a picture (`.jpg`, `.jpeg`, `.png`, `.webp`, `.gif`) is a 400
    // with the sentence of the real backend. The address of a new photo is new each time (the
    // real backend gives a random name).
    if (options.path == 'users/me/avatar/' &&
        (options.method == 'PUT' || options.method == 'DELETE')) {
      if (photoAnswer != null) return photoAnswer!(options);
      if (token != 'Bearer $validAccess') {
        return jsonAnswer(
          '{"detail": "Given token not valid for any token type", '
          '"code": "token_not_valid"}',
          401,
        );
      }
      if (options.method == 'DELETE') {
        photoCalls.add('removed');
        profile['avatar_url'] = null;
        return jsonAnswer(jsonEncode(profile), 200);
      }
      final file = (options.data as FormData).files.single.value;
      final name = file.filename ?? '';
      photoCalls.add('$name ${file.length}');
      final isPicture = RegExp(
        r'\.(jpe?g|png|webp|gif)$',
        caseSensitive: false,
      ).hasMatch(name);
      if (!isPicture) {
        return jsonAnswer(
          '{"avatar": ["This file is not a picture. Use a JPEG, PNG, WebP or GIF."]}',
          400,
        );
      }
      profile['avatar_url'] =
          'http://localhost:8000/media/avatars/photo-${photoCalls.length}.jpg';
      return jsonAnswer(jsonEncode(profile), 200);
    }

    // Change password: it needs a good access token. The new password needs 8
    // characters (checked first, like the serializer of the real backend), and
    // the current password must be the right one. A good change ends every login
    // of the user (gap G19): the old tokens stop working, and the answer gives
    // this phone a new pair (like the real backend; there the old access token
    // still works until its end, here it stops at once, which is stricter).
    if (options.path == 'auth/change-password/') {
      if (token != 'Bearer $validAccess') {
        return jsonAnswer(
          '{"detail": "Given token not valid for any token type", '
          '"code": "token_not_valid"}',
          401,
        );
      }
      final body = options.data as Map;
      changePasswordBodies.add(body);
      final newPassword = (body['new_password'] as String).trim();
      if (newPassword.runes.length < 8) {
        return jsonAnswer(
          '{"new_password": ["Ensure this field has at least 8 characters."]}',
          400,
        );
      }
      if ((body['old_password'] as String).trim() != password) {
        return jsonAnswer('{"error": "Incorrect current password."}', 400);
      }
      password = newPassword;
      final number = _next++;
      validAccess = 'access-$number';
      validRefresh = 'refresh-$number';
      return jsonAnswer(
        jsonEncode({
          'message': 'Password has been successfully updated.',
          'tokens': {'access': validAccess, 'refresh': validRefresh},
          'user': {
            'id': profile['id'],
            'email': profile['email'],
            'display_name': profile['display_name'],
          },
        }),
        200,
      );
    }

    // The devices that friends gave to the user, and the commands (7.5).
    if (options.path == 'devices/shared-with-me/' && options.method == 'GET') {
      sharedCalls++;
      if (sharedAnswer != null) return sharedAnswer!(options);
      if (token != 'Bearer $validAccess') return _tokenNotValid();
      return jsonAnswer(jsonEncode(sharedDevices), 200);
    }
    final commandPath = RegExp(r'^devices/([^/]+)/command/$')
        .firstMatch(options.path);
    if (commandPath != null && options.method == 'POST') {
      final id = commandPath.group(1)!;
      commands.add({'device': id, ...options.data as Map<Object?, Object?>});
      if (commandAnswer != null) return commandAnswer!(options);
      if (token != 'Bearer $validAccess') return _tokenNotValid();
      final known = [
        ...sharedDevices,
        ...devices,
      ].any((row) => row['id'] == id);
      if (!known) {
        return jsonAnswer(
          '{"detail": "No Device matches the given query."}',
          404,
        );
      }
      return jsonAnswer('{"status": "sent"}', 202);
    }

    // The devices of the user (7.4).
    if (options.path == 'devices/' && options.method == 'GET') {
      devicesCalls++;
      if (devicesAnswer != null) return devicesAnswer!(options);
      if (token != 'Bearer $validAccess') return _tokenNotValid();
      return jsonAnswer(jsonEncode(devices), 200);
    }
    if (options.path == 'devices/' && options.method == 'POST') {
      final body = options.data as Map<Object?, Object?>;
      registerBodies.add(body);
      if (registerAnswer != null) return registerAnswer!(options);
      if (token != 'Bearer $validAccess') return _tokenNotValid();
      final known = devices
          .where((row) => row['client_id'] == body['client_id'])
          .firstOrNull;
      final device =
          known ??
          {
            'id': 'device-${++_deviceNumber}',
            'client_id': body['client_id'],
            'is_online': false,
            'last_seen': null,
            'now_playing': null,
            'delegations': <Object?>[],
            'created_at': '2026-10-28T10:00:00Z',
          };
      device['name'] = body['name'];
      device['platform'] = body['platform'];
      device['app_version'] = body['app_version'];
      if (known == null) devices.add(device);
      return jsonAnswer(jsonEncode(device), known == null ? 201 : 200);
    }
    final devicePath = RegExp(r'^devices/([^/]+)/(delegate/(?:([^/]+)/)?)?$')
        .firstMatch(options.path);
    if (devicePath != null && devicePath.group(1) != 'shared-with-me') {
      deviceChanges.add('${options.method} ${options.path}');
      if (deviceChangeAnswer != null) return deviceChangeAnswer!(options);
      if (token != 'Bearer $validAccess') return _tokenNotValid();
      final device = devices
          .where((row) => row['id'] == devicePath.group(1))
          .firstOrNull;
      if (device == null) {
        return jsonAnswer(
          '{"detail": "No Device matches the given query."}',
          404,
        );
      }
      final delegations = device['delegations']! as List<Object?>;
      final friendId = devicePath.group(3);
      if (devicePath.group(2) == null && options.method == 'DELETE') {
        devices.remove(device);
        return ResponseBody.fromString('', 204);
      }
      if (friendId == null && options.method == 'POST') {
        final body = options.data as Map<Object?, Object?>;
        final id = '${body['user_id']}';
        final person = _friendById(id);
        if (person == null) {
          return jsonAnswer(
            '{"user_id": ["You can give the control only to an accepted friend."]}',
            400,
          );
        }
        final row = <String, Object?>{
          'user': {
            'id': id,
            'display_name': person['name'],
            'avatar_url': person['avatar'],
            'is_premium': person['premium'] == true,
          },
          'scope': body['scope'],
          'created_at': '2026-10-28T10:05:00Z',
          'updated_at': '2026-10-28T10:05:00Z',
        };
        final index = delegations.indexWhere(
          (item) => ((item! as Map)['user'] as Map)['id'] == id,
        );
        if (index < 0) {
          delegations.add(row);
        } else {
          delegations[index] = row;
        }
        return jsonAnswer(jsonEncode(row), index < 0 ? 201 : 200);
      }
      if (friendId != null && options.method == 'DELETE') {
        final before = delegations.length;
        delegations.removeWhere(
          (item) => ((item! as Map)['user'] as Map)['id'] == friendId,
        );
        if (delegations.length == before) {
          return jsonAnswer(
            '{"error": "This person has no control of this device."}',
            404,
          );
        }
        return ResponseBody.fromString('', 204);
      }
    }

    // A slow call: its answer comes late, after a refresh could have ended. (Any
    // other address that is not one of the above is a call with no meaning of its
    // own: it only needs a good token. `users/<id>/` is not one of them since 2.16.)
    if (options.path == 'things/slow/') {
      await Future<void>.delayed(const Duration(milliseconds: 90));
    }

    if (token == 'Bearer $validAccess') {
      return jsonAnswer('{"ok": true}', 200);
    }
    return jsonAnswer(
      '{"detail": "Given token not valid for any token type", '
      '"code": "token_not_valid"}',
      401,
    );
  }
}
