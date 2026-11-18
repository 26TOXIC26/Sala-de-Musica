import 'person.dart';
import 'track.dart';

/// What a friend may do with a device of the user (plan.md 5.11).
enum DeviceScope {
  /// Play and pause what the device plays.
  playback('PLAYBACK', 'Play and pause only'),

  /// Start a song on the device (Figma: *Queue additions only*; the player has no
  /// queue).
  songs('SONGS', 'Song choice only'),

  /// Both (Figma: *Full playback + queue authority*).
  full('FULL', 'Full playback + song choice');

  const DeviceScope(this.apiName, this.words);

  /// The name in the API.
  final String apiName;

  /// What the app shows, for example under the name of the friend.
  final String words;

  /// The scope of [value] (`PLAYBACK`, `SONGS`, `FULL`), or `null`.
  static DeviceScope? fromAnswer(Object? value) =>
      values.where((scope) => scope.apiName == value).firstOrNull;

  /// The friend may play and pause.
  bool get allowsPlayback => this != songs;

  /// The friend may start a song.
  bool get allowsSongs => this != playback;
}

/// What a device plays, as the device itself said it: a song (or none) and whether it
/// is playing or paused.
class NowPlaying {
  const NowPlaying({required this.track, required this.playing});

  /// The song, or `null` when nothing was started.
  final Track? track;

  final bool playing;

  /// Reads `{"track": {...} or null, "playing": true}`. Gives `null` when it is not
  /// that shape.
  static NowPlaying? fromAnswer(Object? value) {
    if (value is! Map) return null;
    final playing = value['playing'];
    if (playing is! bool) return null;
    return NowPlaying(
      track: Track.fromAnswer(value['track']),
      playing: playing,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is NowPlaying && other.track == track && other.playing == playing;

  @override
  int get hashCode => Object.hash(track, playing);
}

/// A friend who controls a device of the user, and how.
class DeviceDelegation {
  const DeviceDelegation({required this.friend, required this.scope});

  final Person friend;
  final DeviceScope scope;

  /// Reads one item of `delegations`: `{"user": {"id", "display_name",
  /// "avatar_url"}, "scope": ...}`. Gives `null` without a user id or a known scope.
  static DeviceDelegation? fromAnswer(Object? row) {
    if (row is! Map) return null;
    final friend = personFromAnswer(row['user']);
    final scope = DeviceScope.fromAnswer(row['scope']);
    if (friend == null || scope == null) return null;
    return DeviceDelegation(friend: friend, scope: scope);
  }

  @override
  bool operator ==(Object other) =>
      other is DeviceDelegation &&
      other.friend == friend &&
      other.scope == scope;

  @override
  int get hashCode => Object.hash(friend, scope);
}

/// A device of the user: one copy of the app where they are logged in (`GET
/// devices/`).
class Device {
  const Device({
    required this.id,
    required this.clientId,
    required this.name,
    this.platform = '',
    this.appVersion = '',
    this.isOnline = false,
    this.lastSeen,
    this.nowPlaying,
    this.delegations = const [],
  });

  final String id;

  /// The random id that the app keeps on the device.
  final String clientId;

  /// The name of the device, for example *Pixel 8* or *Chrome on Linux*.
  final String name;

  final String platform;
  final String appVersion;

  /// The player of the device is connected now.
  final bool isOnline;

  /// When the device was last heard, or `null` when it never connected.
  final DateTime? lastSeen;

  final NowPlaying? nowPlaying;

  /// The friends who control it.
  final List<DeviceDelegation> delegations;

  /// Reads one device of `GET devices/` (or the answer of `POST devices/`). Gives
  /// `null` without an id. An empty name is *Unnamed device*; a delegation that is
  /// not right is left out.
  static Device? fromAnswer(Object? row) {
    if (row is! Map) return null;
    final id = _text(row['id']);
    if (id.isEmpty) return null;
    final name = _text(row['name']);
    final delegations = row['delegations'];
    return Device(
      id: id,
      clientId: _text(row['client_id']),
      name: name.isEmpty ? 'Unnamed device' : name,
      platform: _text(row['platform']),
      appVersion: _text(row['app_version']),
      isOnline: row['is_online'] == true,
      lastSeen: _time(row['last_seen']),
      nowPlaying: NowPlaying.fromAnswer(row['now_playing']),
      delegations: [
        if (delegations is List)
          for (final item in delegations) ?DeviceDelegation.fromAnswer(item),
      ],
    );
  }

  /// The same device with [delegations].
  Device withDelegations(List<DeviceDelegation> delegations) {
    return Device(
      id: id,
      clientId: clientId,
      name: name,
      platform: platform,
      appVersion: appVersion,
      isOnline: isOnline,
      lastSeen: lastSeen,
      nowPlaying: nowPlaying,
      delegations: delegations,
    );
  }

  @override
  String toString() => 'Device($name)';
}

/// A device that a friend gave to the user (`GET devices/shared-with-me/`): its owner,
/// what it plays, and what the user may do with it ([scope]).
class SharedDevice {
  const SharedDevice({
    required this.id,
    required this.name,
    required this.owner,
    required this.scope,
    this.platform = '',
    this.isOnline = false,
    this.lastSeen,
    this.nowPlaying,
  });

  final String id;
  final String name;

  /// The friend who gave it.
  final Person owner;

  /// What the user may do with it.
  final DeviceScope scope;

  final String platform;

  /// The player of the device is connected now.
  final bool isOnline;

  final DateTime? lastSeen;
  final NowPlaying? nowPlaying;

  /// Reads one item of `GET devices/shared-with-me/`. Gives `null` without an id, an
  /// owner or a known scope. An empty name is *Unnamed device*.
  static SharedDevice? fromAnswer(Object? row) {
    if (row is! Map) return null;
    final id = _text(row['id']);
    final owner = personFromAnswer(row['owner']);
    final scope = DeviceScope.fromAnswer(row['scope']);
    if (id.isEmpty || owner == null || scope == null) return null;
    final name = _text(row['name']);
    return SharedDevice(
      id: id,
      name: name.isEmpty ? 'Unnamed device' : name,
      owner: owner,
      scope: scope,
      platform: _text(row['platform']),
      isOnline: row['is_online'] == true,
      lastSeen: _time(row['last_seen']),
      nowPlaying: NowPlaying.fromAnswer(row['now_playing']),
    );
  }

  /// The same device with what its socket said (`STATE`): online or not, and what it
  /// plays.
  SharedDevice withState({required bool isOnline, NowPlaying? nowPlaying}) {
    return SharedDevice(
      id: id,
      name: name,
      owner: owner,
      scope: scope,
      platform: platform,
      isOnline: isOnline,
      lastSeen: lastSeen,
      nowPlaying: nowPlaying,
    );
  }

  @override
  String toString() => 'SharedDevice($name of ${owner.name})';
}

/// A song as the devices API wants it (a command `play_track`, the state of a player):
/// the names of a suggestion in a room.
Map<String, Object?> trackBody(Track track) => {
  'track_id': track.id,
  'title': track.title,
  'artist': track.artist,
  if (track.artworkUrl != null) 'album_art_url': track.artworkUrl,
  if (track.previewUrl != null) 'preview_audio_url': track.previewUrl,
  'duration_sec': track.durationSec,
};

/// Reads a person of the devices API: `{"id", "display_name", "avatar_url", "is_premium"}`.
Person? personFromAnswer(Object? value) {
  if (value is! Map) return null;
  final id = _text(value['id']);
  if (id.isEmpty) return null;
  final name = _text(value['display_name']);
  final picture = _text(value['avatar_url']);
  return Person(
    id: id,
    name: name.isEmpty ? 'Unknown' : name,
    avatarUrl: picture.isEmpty ? null : picture,
    premium: value['is_premium'] == true,
  );
}

String _text(Object? value) => value is String ? value.trim() : '';

DateTime? _time(Object? value) =>
    value is String ? DateTime.tryParse(value)?.toUtc() : null;
