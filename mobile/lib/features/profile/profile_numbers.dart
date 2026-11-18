import '../../data/event_room.dart';
import '../../data/playlist.dart';
import '../playlists/playlist_text.dart';

int roomsHosted(List<EventRoom> events, String myId) {
  return events.where((event) => event.creatorId == myId).length;
}

List<Playlist> myCrates(List<Playlist> playlists, String myId) {
  DateTime when(Playlist p) =>
      p.updatedAt ?? p.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
  return [
    for (final playlist in playlists)
      if (playlist.creatorId == myId) playlist,
  ]..sort((a, b) => when(b).compareTo(when(a)));
}

int sharedCrates(List<Playlist> playlists, String myId) {
  return myCrates(
    playlists,
    myId,
  ).where((playlist) => playlist.isPublic).length;
}

String crateLine(Playlist playlist) {
  final description = playlistLine(playlist);
  if (description != null) return description;
  final artists = firstArtists(playlist);
  return artists.isEmpty ? 'No songs yet' : artists.join(', ');
}
