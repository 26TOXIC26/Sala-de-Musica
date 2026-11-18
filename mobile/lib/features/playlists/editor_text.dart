import '../../core/format/duration_text.dart';
import '../../core/format/time_ago.dart';
import '../../data/playlist.dart';

String membersButtonText(int count) =>
    count == 1 ? '1 Member' : '$count Members';

bool isRecentlyAdded(PlaylistTrack track, DateTime now) {
  final added = track.addedAt;
  return added != null && now.difference(added) < const Duration(hours: 1);
}

({String name, String after})? addedByParts(
  PlaylistTrack track, {
  required DateTime now,
  String? myId,
}) {
  final isMine = myId != null && myId.isNotEmpty && track.addedById == myId;
  final name = isMine ? 'You' : track.addedByName;
  if (name == null) return null;
  if (!isRecentlyAdded(track, now)) return (name: name, after: '');
  final ago = timeAgo(track.addedAt, now: now);
  return (name: name, after: ' ${ago == 'Just now' ? 'just now' : ago}');
}

String? addedByText(
  PlaylistTrack track, {
  required DateTime now,
  String? myId,
}) {
  final parts = addedByParts(track, now: now, myId: myId);
  return parts == null ? null : 'Added by ${parts.name}${parts.after}';
}

String? trackLengthText(PlaylistTrack track) {
  return track.durationSec > 0 ? durationText(track.durationSec) : null;
}
