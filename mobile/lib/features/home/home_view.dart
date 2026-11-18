import '../../core/format/event_time_text.dart';
import '../../data/event_room.dart';
import '../../data/playlist.dart';
import '../../data/track.dart';
import '../playlists/playlist_text.dart';

class HomeView {
  HomeView({required List<EventRoom> events, required this.now})
    : events = List.unmodifiable(events);

  final List<EventRoom> events;
  final DateTime now;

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

  static DateTime _wentLive(EventRoom event) =>
      event.windowStart ?? _made(event);

  static DateTime _made(EventRoom event) =>
      event.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
}

String badgeTimeText(EventRoom event, DateTime now) {
  if (event.isLive(now)) return 'Live';
  final text = startsInText(
    start: event.windowStart,
    end: event.windowEnd,
    now: now,
  );
  return text.startsWith('Starts ') ? text.substring('Starts '.length) : text;
}

const tasteLimit = 6;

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

String tasteLine(Playlist playlist) {
  final artists = firstArtists(playlist);
  return artists.isEmpty
      ? 'Curated by ${playlist.creatorName}'
      : artists.join(', ');
}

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
