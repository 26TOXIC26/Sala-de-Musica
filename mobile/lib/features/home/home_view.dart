import '../../core/format/event_time_text.dart';
import '../../data/event_room.dart';
import '../../data/playlist.dart';
import '../../data/track.dart';
import '../playlists/playlist_text.dart';

/// What the Home page shows from the rooms of `GET events/`, at the time [now].
///
/// - **Live** rooms are inside their time window (no window: always open).
/// - **The beacon** (the card *Live Beacon*) is the live room that went live last (the start
///   of its window, else the time it was made). The app does not ask for the position on the
///   Home page, so it does not say how far the room is.
/// - **The busiest** live room is the one with the most songs (a room with no song is never
///   the busiest): the card *Community Queue In Play* shows the song that leads its queue.
/// - **The curated rooms** (*Curated Active Events*) are the rooms that are not over: the live
///   ones first, then the ones that start the soonest, then the newest; 2 at most (*Explore
///   all* opens the Events tab with all of them).
class HomeView {
  HomeView({required List<EventRoom> events, required this.now})
    : events = List.unmodifiable(events);

  final List<EventRoom> events;
  final DateTime now;

  /// How many rooms *Curated Active Events* shows.
  static const curatedLimit = 2;

  List<EventRoom> get live => [
    for (final event in events)
      if (event.isLive(now)) event,
  ];

  EventRoom? get beacon {
    EventRoom? best;
    for (final event in live) {
      if (best == null || _wentLive(event).isAfter(_wentLive(best))) {
        best = event;
      }
    }
    return best;
  }

  EventRoom? get busiest {
    EventRoom? best;
    for (final event in live) {
      if (event.tracksCount < 1) continue;
      if (best == null ||
          event.tracksCount > best.tracksCount ||
          (event.tracksCount == best.tracksCount &&
              _wentLive(event).isAfter(_wentLive(best)))) {
        best = event;
      }
    }
    return best;
  }

  List<EventRoom> get curated {
    final open = [
      for (final event in events)
        if (!event.hasEnded(now)) event,
    ];
    open.sort((a, b) {
      final aLive = a.isLive(now), bLive = b.isLive(now);
      if (aLive != bLive) return aLive ? -1 : 1;
      if (!aLive) {
        final byStart = a.windowStart!.compareTo(b.windowStart!);
        if (byStart != 0) return byStart;
      }
      return _made(b).compareTo(_made(a));
    });
    return open.take(curatedLimit).toList();
  }

  /// When [event] went live (or will): the start of its window, else the time it was made.
  static DateTime _wentLive(EventRoom event) =>
      event.windowStart ?? _made(event);

  static DateTime _made(EventRoom event) =>
      event.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
}

/// The words of the small badge on the cover of an event card: *Live*, or the time until it
/// starts, short (*in 40m*, *in 2h 10m*, *in 3d*).
String badgeTimeText(EventRoom event, DateTime now) {
  if (event.isLive(now)) return 'Live';
  final text = startsInText(
    start: event.windowStart,
    end: event.windowEnd,
    now: now,
  );
  return text.startsWith('Starts ') ? text.substring('Starts '.length) : text;
}

/// How many playlists *Based on Your Taste* shows at most (so also the most cards that a wide
/// page fits on the width of its row).
const tasteLimit = 6;

/// The public playlists for *Based on Your Taste*: the newest first (the last change, else
/// when it was made), [tasteLimit] at most. (Playlists have no genre yet, so this is not a
/// real match of taste.)
List<Playlist> tastePicks(List<Playlist> playlists) {
  final public = [
    for (final playlist in playlists)
      if (playlist.isPublic) playlist,
  ];
  DateTime when(Playlist p) =>
      p.updatedAt ?? p.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
  public.sort((a, b) => when(b).compareTo(when(a)));
  return public.take(tasteLimit).toList();
}

/// The line under a taste card: the first two artists of the playlist (each once), or
/// *Curated by* and the name of its creator when it has no song.
String tasteLine(Playlist playlist) {
  final artists = firstArtists(playlist);
  return artists.isEmpty
      ? 'Curated by ${playlist.creatorName}'
      : artists.join(', ');
}

/// The first song of [playlist] that has a preview, as a song for the player, or `null`.
Track? firstPlayable(Playlist playlist) {
  for (final track in playlist.tracks) {
    final preview = track.previewUrl;
    if (preview == null || preview.isEmpty) continue;
    return Track(
      id: track.trackId,
      title: track.title,
      artist: track.artist,
      artworkUrl: track.artworkUrl,
      durationSec: track.durationSec,
      previewUrl: preview,
    );
  }
  return null;
}
