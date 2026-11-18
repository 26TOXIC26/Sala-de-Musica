import 'package:flutter/widgets.dart';

import '../../core/format/duration_text.dart';
import '../../core/format/time_ago.dart';
import '../../data/playlist.dart';

String tracksCountText(int count) => count == 1 ? '1 track' : '$count tracks';

String playlistMetricsText(Playlist playlist) {
  final count = tracksCountText(playlist.tracksCount);
  final seconds = playlist.totalSeconds;
  return seconds > 0 ? '$count · ${shortDurationText(seconds)}' : count;
}

String? playlistLine(Playlist playlist) {
  for (final line in playlist.description.split('\n')) {
    final text = line.trim();
    if (text.isNotEmpty) return text;
  }
  return null;
}

List<String> firstArtists(Playlist playlist, {int count = 2}) {
  final artists = <String>[];
  for (final track in playlist.tracks) {
    if (artists.length == count) break;
    final artist = track.artist.trim();
    if (artist.isEmpty || artists.contains(artist)) continue;
    artists.add(artist);
  }
  return artists;
}

String? editedAgoText(Playlist playlist, DateTime now) {
  final time = playlist.updatedAt;
  if (time == null) return null;
  final ago = timeAgo(time, now: now);
  return ago == 'Just now' ? 'Edited just now' : 'Edited $ago';
}

ImageProvider? playlistCover(Playlist playlist) {
  for (final track in playlist.tracks) {
    final url = track.artworkUrl;
    if (url != null) return NetworkImage(url);
  }
  return null;
}

List<ImageProvider?> playlistCovers(Playlist playlist) {
  return [
    for (final track in playlist.tracks.take(4))
      track.artworkUrl == null ? null : NetworkImage(track.artworkUrl!),
  ];
}
