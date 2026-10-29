import '../../core/format/duration_text.dart';
import '../../core/format/time_ago.dart';
import '../../data/playlist.dart';

/// *5 Members*, *1 Member*: the words of the button under the title of the editor.
String membersButtonText(int count) =>
    count == 1 ? '1 Member' : '$count Members';

/// Was the song added in the last hour? The editor shows such a song in green, with the time
/// (*Added by Sara 2m ago*). A song with no time is not recent. A time a little in the
/// future (the clock of the other phone runs fast) counts as recent.
bool isRecentlyAdded(PlaylistTrack track, DateTime now) {
  final added = track.addedAt;
  return added != null && now.difference(added) < const Duration(hours: 1);
}

/// The line about who added a song, in two pieces: the **name** (*Sara*, or *You* for the
/// song of the user: [myId] is the id of the user) and what comes **after** it, with its
/// space (` 2m ago` for a recent song, nothing for an older one). `null` when nobody is
/// known (the account is gone): the row has no line. The pieces let the row make the name a
/// link; the line itself is `Added by` and the two pieces ([addedByText]).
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

/// The line about who added a song: *Added by Sara 2m ago* (a recent song), *Added by Devon*
/// (an older one), *Added by You* (the song of the user). `null` when nobody is known.
String? addedByText(
  PlaylistTrack track, {
  required DateTime now,
  String? myId,
}) {
  final parts = addedByParts(track, now: now, myId: myId);
  return parts == null ? null : 'Added by ${parts.name}${parts.after}';
}

/// The length of a song as *4:18*, or `null` when the backend does not know it (the row
/// shows no length).
String? trackLengthText(PlaylistTrack track) {
  return track.durationSec > 0 ? durationText(track.durationSec) : null;
}
