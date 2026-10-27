import 'playlist.dart';

/// A song that the user dropped in another place of the list, worked out before anything
/// moves. The editor needs it twice: to show the new order at once, and to tell the backend
/// where the song went (`PUT playlists/{id}/reorder/` wants the numbers of the songs just
/// above and just below the dropped one, plan 5.9).
class TrackMove {
  const TrackMove({
    required this.track,
    required this.from,
    required this.to,
    this.previous,
    this.next,
  });

  /// The song that moves.
  final PlaylistTrack track;

  /// Its place in the list before the move, and after it (0 is the top).
  final int from;
  final int to;

  /// The song just above and the song just below the dropped song, **in the new order**.
  /// `null` at the top (no song above) and at the end (no song below).
  final PlaylistTrack? previous;
  final PlaylistTrack? next;

  /// The numbers the backend wants (`prev_position` and `next_position`).
  double? get previousPosition => previous?.position;
  double? get nextPosition => next?.position;

  /// The number that the song gets. The same rule as `calculate_fractional_position` of the
  /// backend: between two songs it is the middle; at the end it is 1000 after the last one;
  /// at the top it is half of the first one; alone it is 1000.
  double get newPosition {
    final above = previousPosition;
    final below = nextPosition;
    if (above != null && below != null) return (above + below) / 2;
    if (above != null) return above + 1000;
    if (below != null) return below / 2;
    return 1000;
  }
}

/// Works out the move of the song at [from] to the place [to], where [to] is the place the
/// song has **after** the move (what `onReorderItem` of Flutter's reorderable list gives).
/// Gives `null` when nothing would change: the same place, or a number that is not in the
/// list.
TrackMove? planMove(List<PlaylistTrack> tracks, int from, int to) {
  if (from < 0 || from >= tracks.length) return null;
  if (to < 0 || to >= tracks.length || to == from) return null;
  final others = [...tracks]..removeAt(from);
  return TrackMove(
    track: tracks[from],
    from: from,
    to: to,
    previous: to > 0 ? others[to - 1] : null,
    next: to < others.length ? others[to] : null,
  );
}

/// The list after [move]: the song is in its new place with its new number.
List<PlaylistTrack> applyMove(List<PlaylistTrack> tracks, TrackMove move) {
  final moved = [...tracks]..removeAt(move.from);
  moved.insert(move.to, move.track.withPosition(move.newPosition));
  return moved;
}
