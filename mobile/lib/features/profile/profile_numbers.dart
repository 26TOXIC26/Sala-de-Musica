import '../../data/event_room.dart';
import '../../data/playlist.dart';
import '../playlists/playlist_text.dart';

/// How many rooms the user [myId] made, among the rooms of `GET events/` (the backend
/// gives every room the user made, the ones that are over and the private ones too).
int roomsHosted(List<EventRoom> events, String myId) {
  return events.where((event) => event.creatorId == myId).length;
}

/// The crates of the user [myId]: the playlists they made (public or private), the newest
/// change first (the last change, else when it was made).
List<Playlist> myCrates(List<Playlist> playlists, String myId) {
  DateTime when(Playlist p) =>
      p.updatedAt ?? p.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
  return [
    for (final playlist in playlists)
      if (playlist.creatorId == myId) playlist,
  ]..sort((a, b) => when(b).compareTo(when(a)));
}

/// How many crates of the user [myId] every listener can open: the public playlists they
/// made (*Shared Crates*, in the public layer of the profile).
int sharedCrates(List<Playlist> playlists, String myId) {
  return myCrates(
    playlists,
    myId,
  ).where((playlist) => playlist.isPublic).length;
}

/// The line under the name of a crate: the first line of its description, else its first
/// two artists, else *No songs yet*.
String crateLine(Playlist playlist) {
  final description = playlistLine(playlist);
  if (description != null) return description;
  final artists = firstArtists(playlist);
  return artists.isEmpty ? 'No songs yet' : artists.join(', ');
}
