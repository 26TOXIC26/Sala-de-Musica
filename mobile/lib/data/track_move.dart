import 'playlist.dart';

class TrackMove {
  const TrackMove({
    required this.track,
    required this.from,
    required this.to,
    this.previous,
    this.next,
  });

  final PlaylistTrack track;

  final int from;
  final int to;

  final PlaylistTrack? previous;
  final PlaylistTrack? next;

  double? get previousPosition => previous?.position;
  double? get nextPosition => next?.position;

  double get newPosition {
    final above = previousPosition;
    final below = nextPosition;
    if (above != null && below != null) return (above + below) / 2;
    if (above != null) return above + 1000;
    if (below != null) return below / 2;
    return 1000;
  }
}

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

List<PlaylistTrack> applyMove(List<PlaylistTrack> tracks, TrackMove move) {
  final moved = [...tracks]..removeAt(move.from);
  moved.insert(move.to, move.track.withPosition(move.newPosition));
  return moved;
}
