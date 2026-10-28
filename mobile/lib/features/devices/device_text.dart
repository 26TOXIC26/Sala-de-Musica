import '../../core/format/time_ago.dart';
import '../../data/device.dart';
import 'device_card.dart';

/// The look of the card of [device]: in standby when its player is not connected,
/// *shared* when a friend controls it, and *host* when only its owner does.
DeviceCardLook deviceLook(Device device) {
  if (!device.isOnline) return DeviceCardLook.standby;
  return device.delegations.isEmpty
      ? DeviceCardLook.host
      : DeviceCardLook.shared;
}

/// The small line of the card of [device] at [now]: what a shared device plays,
/// *Controlled by You (Host)* for a device of its owner only, and when a device in
/// standby was last heard.
String deviceLine(Device device, DateTime now) {
  if (!device.isOnline) return lastSeenText(device.lastSeen, now);
  if (device.delegations.isEmpty) return 'Controlled by You (Host)';
  return 'Connected · ${nowPlayingText(device.nowPlaying)}';
}

/// What a device plays: *Playing Get Lucky*, *Paused · Get Lucky*, or *Nothing
/// playing*.
String nowPlayingText(NowPlaying? nowPlaying) {
  final track = nowPlaying?.track;
  if (nowPlaying == null || track == null) return 'Nothing playing';
  return nowPlaying.playing
      ? 'Playing ${track.title}'
      : 'Paused · ${track.title}';
}

/// When a device was last heard: *Last seen just now*, *Last seen 5m ago*, or *Not
/// connected yet* for a device whose player never connected.
String lastSeenText(DateTime? lastSeen, DateTime now) {
  if (lastSeen == null) return 'Not connected yet';
  final ago = timeAgo(lastSeen, now: now);
  return 'Last seen ${ago[0].toLowerCase()}${ago.substring(1)}';
}
