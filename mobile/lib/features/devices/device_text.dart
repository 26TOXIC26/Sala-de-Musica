import '../../core/format/time_ago.dart';
import '../../data/device.dart';
import 'device_card.dart';

DeviceCardLook deviceLook(Device device) {
  if (!device.isOnline) return DeviceCardLook.standby;
  return device.delegations.isEmpty
      ? DeviceCardLook.host
      : DeviceCardLook.shared;
}

String deviceLine(Device device, DateTime now) {
  if (!device.isOnline) return lastSeenText(device.lastSeen, now);
  if (device.delegations.isEmpty) return 'Controlled by You (Host)';
  return 'Connected · ${nowPlayingText(device.nowPlaying)}';
}

String nowPlayingText(NowPlaying? nowPlaying) {
  final track = nowPlaying?.track;
  if (nowPlaying == null || track == null) return 'Nothing playing';
  return nowPlaying.playing
      ? 'Playing ${track.title}'
      : 'Paused · ${track.title}';
}

String lastSeenText(DateTime? lastSeen, DateTime now) {
  if (lastSeen == null) return 'Not connected yet';
  final ago = timeAgo(lastSeen, now: now);
  return 'Last seen ${ago[0].toLowerCase()}${ago.substring(1)}';
}
