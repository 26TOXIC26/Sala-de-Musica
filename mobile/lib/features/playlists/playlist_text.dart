import 'package:flutter/widgets.dart';

import '../../core/format/duration_text.dart';
import '../../core/format/time_ago.dart';
import '../../data/playlist.dart';

/// *1 track*, *28 tracks*.
String tracksCountText(int count) => count == 1 ? '1 track' : '$count tracks';

/// The numbers under a title: *42 tracks · 2h 10m*. A playlist whose songs have no length
/// shows the count only.
String playlistMetricsText(Playlist playlist) {
  final count = tracksCountText(playlist.tracksCount);
  final seconds = playlist.totalSeconds;
  return seconds > 0 ? '$count · ${shortDurationText(seconds)}' : count;
}

/// The line under a title: the first line of the description, or `null` when there is
/// none (the card does not draw an empty line).
String? playlistLine(Playlist playlist) {
  for (final line in playlist.description.split('\n')) {
    final text = line.trim();
    if (text.isNotEmpty) return text;
  }
  return null;
}

/// The first [count] artists of the songs of [playlist], each once, in the order of the
/// songs (an artist with no name is skipped).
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

/// *Edited 2m ago*, *Edited just now*; `null` when the playlist has no time.
String? editedAgoText(Playlist playlist, DateTime now) {
  final time = playlist.updatedAt;
  if (time == null) return null;
  final ago = timeAgo(time, now: now);
  return ago == 'Just now' ? 'Edited just now' : 'Edited $ago';
}

/// The picture of a playlist in a card: the cover of its first song that has one, or
/// `null` (the card draws the music note).
ImageProvider? playlistCover(Playlist playlist) {
  for (final track in playlist.tracks) {
    final url = track.artworkUrl;
    if (url != null) return NetworkImage(url);
  }
  return null;
}

/// The 4 pictures of the big card: the covers of the first 4 songs, in order. A song with
/// no cover, or a playlist with fewer than 4 songs, gives `null` (a music note in the
/// collage).
List<ImageProvider?> playlistCovers(Playlist playlist) {
  return [
    for (final track in playlist.tracks.take(4))
      track.artworkUrl == null ? null : NetworkImage(track.artworkUrl!),
  ];
}
