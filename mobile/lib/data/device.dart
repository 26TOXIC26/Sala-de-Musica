import 'person.dart';
import 'track.dart';

enum DeviceScope {
  playback('PLAYBACK', 'Play and pause only'),

  songs('SONGS', 'Song choice only'),

  full('FULL', 'Full playback + song choice');

  const DeviceScope(this.apiName, this.words);

  final String apiName;

  final String words;

  static DeviceScope? fromAnswer(Object? value) =>
      values.where((scope) => scope.apiName == value).firstOrNull;

  bool get allowsPlayback => this != songs;

  bool get allowsSongs => this != playback;
}

class NowPlaying {
  const NowPlaying({required this.track, required this.playing});

  final Track? track;

  final bool playing;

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

class DeviceDelegation {
  const DeviceDelegation({required this.friend, required this.scope});

  final Person friend;
  final DeviceScope scope;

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

  final String clientId;

  final String name;

  final String platform;
  final String appVersion;

  final bool isOnline;

  final DateTime? lastSeen;

  final NowPlaying? nowPlaying;

  final List<DeviceDelegation> delegations;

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

  final Person owner;

  final DeviceScope scope;

  final String platform;

  final bool isOnline;

  final DateTime? lastSeen;
  final NowPlaying? nowPlaying;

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

Map<String, Object?> trackBody(Track track) => {
  'track_id': track.id,
  'title': track.title,
  'artist': track.artist,
  if (track.artworkUrl != null) 'album_art_url': track.artworkUrl,
  if (track.previewUrl != null) 'preview_audio_url': track.previewUrl,
  'duration_sec': track.durationSec,
};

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
