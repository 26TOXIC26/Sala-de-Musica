import 'package:app/data/playlist.dart';
import 'package:app/data/track_move.dart';
import 'package:flutter_test/flutter_test.dart';

// The move of a song (mini phase 5.11): where it goes, which songs are above and below it
// then, and the number it gets. Four songs, A B C D, with the numbers of the backend.

List<PlaylistTrack> _songs([int count = 4]) => [
  for (var i = 0; i < count; i++)
    PlaylistTrack(
      id: 'row-${String.fromCharCode(65 + i)}',
      trackId: '${100 + i}',
      title: 'Song ${String.fromCharCode(65 + i)}',
      artist: 'Artist',
      position: (i + 1) * 1000.0,
    ),
];

String _order(List<PlaylistTrack> tracks) =>
    tracks.map((track) => track.title.substring(5)).join();

void main() {
  group('planMove: the neighbours of the dropped song', () {
    test('to the top: nothing above, the old first song below', () {
      final move = planMove(_songs(), 3, 0)!;

      expect(move.track.title, 'Song D');
      expect(move.from, 3);
      expect(move.to, 0);
      expect(move.previous, isNull);
      expect(move.next?.title, 'Song A');
      expect(move.previousPosition, isNull);
      expect(move.nextPosition, 1000.0);
    });

    test('to the end: the old last song above, nothing below', () {
      final move = planMove(_songs(), 0, 3)!;

      expect(move.previous?.title, 'Song D');
      expect(move.next, isNull);
      expect(move.previousPosition, 4000.0);
      expect(move.nextPosition, isNull);
    });

    test('down in the middle: B goes between C and D', () {
      final move = planMove(_songs(), 1, 2)!;

      expect(move.previous?.title, 'Song C');
      expect(move.next?.title, 'Song D');
    });

    test('up in the middle: C goes between A and B', () {
      final move = planMove(_songs(), 2, 1)!;

      expect(move.previous?.title, 'Song A');
      expect(move.next?.title, 'Song B');
    });

    test('one place down from the top, and one place up from the end', () {
      final down = planMove(_songs(), 0, 1)!;
      expect(down.previous?.title, 'Song B');
      expect(down.next?.title, 'Song C');

      final up = planMove(_songs(), 3, 2)!;
      expect(up.previous?.title, 'Song B');
      expect(up.next?.title, 'Song C');
    });

    test('the moved song is never its own neighbour', () {
      final tracks = _songs();
      for (var from = 0; from < tracks.length; from++) {
        for (var to = 0; to < tracks.length; to++) {
          final move = planMove(tracks, from, to);
          if (move == null) continue;
          expect(move.previous?.id, isNot(move.track.id));
          expect(move.next?.id, isNot(move.track.id));
        }
      }
    });

    test('the neighbours are the ones of the new order, for every move', () {
      final tracks = _songs();
      for (var from = 0; from < tracks.length; from++) {
        for (var to = 0; to < tracks.length; to++) {
          final move = planMove(tracks, from, to);
          if (move == null) continue;
          final after = applyMove(tracks, move);
          expect(after[move.to].id, move.track.id);
          expect(
            move.previous?.id,
            move.to > 0 ? after[move.to - 1].id : isNull,
          );
          expect(
            move.next?.id,
            move.to < after.length - 1 ? after[move.to + 1].id : isNull,
          );
        }
      }
    });
  });

  group('planMove: nothing to do', () {
    test('the same place gives null', () {
      expect(planMove(_songs(), 2, 2), isNull);
      expect(planMove(_songs(), 0, 0), isNull);
      expect(planMove(_songs(), 3, 3), isNull);
    });

    test('a place that is not in the list gives null', () {
      expect(planMove(_songs(), -1, 2), isNull);
      expect(planMove(_songs(), 4, 2), isNull);
      expect(planMove(_songs(), 1, -1), isNull);
      expect(planMove(_songs(), 1, 4), isNull);
    });

    test('an empty list and a list of one song give null', () {
      expect(planMove(const [], 0, 0), isNull);
      expect(planMove(const [], 0, 1), isNull);
      expect(planMove(_songs(1), 0, 0), isNull);
      expect(planMove(_songs(1), 0, 1), isNull);
    });

    test('the list is not changed', () {
      final tracks = _songs();

      planMove(tracks, 0, 3);

      expect(_order(tracks), 'ABCD');
    });
  });

  group('the number of the moved song (the rule of the backend)', () {
    test('between two songs: the middle', () {
      expect(planMove(_songs(), 1, 2)!.newPosition, 3500.0);
      expect(planMove(_songs(), 2, 1)!.newPosition, 1500.0);
    });

    test('at the end: 1000 after the last song', () {
      expect(planMove(_songs(), 0, 3)!.newPosition, 5000.0);
    });

    test('at the top: half of the first song', () {
      expect(planMove(_songs(), 3, 0)!.newPosition, 500.0);
    });

    test('alone (no song above and none below): 1000', () {
      const move = TrackMove(
        track: PlaylistTrack(id: 'x', trackId: '1', title: 't', artist: 'a'),
        from: 0,
        to: 0,
      );

      expect(move.newPosition, 1000.0);
    });

    test('songs with fractions: the middle of 1000 and 1500 is 1250', () {
      final tracks = [
        for (final (i, position) in [1000.0, 1500.0, 3000.0].indexed)
          PlaylistTrack(
            id: 'r$i',
            trackId: '$i',
            title: 'Song ${String.fromCharCode(65 + i)}',
            artist: 'x',
            position: position,
          ),
      ];

      expect(planMove(tracks, 2, 1)!.newPosition, 1250.0);
    });
  });

  group('applyMove', () {
    test('puts the song in its new place with its new number', () {
      final tracks = _songs();

      final after = applyMove(tracks, planMove(tracks, 0, 2)!);

      expect(_order(after), 'BCAD');
      expect(after[2].position, 3500.0);
      expect(after.map((t) => t.id), ['row-B', 'row-C', 'row-A', 'row-D']);
    });

    test('the other songs keep their numbers', () {
      final tracks = _songs();

      final after = applyMove(tracks, planMove(tracks, 3, 0)!);

      expect(_order(after), 'DABC');
      expect(after.map((t) => t.position), [500.0, 1000.0, 2000.0, 3000.0]);
    });

    test('the new order is the order of the numbers', () {
      var tracks = _songs(6);
      for (final (from, to) in [
        (0, 5),
        (5, 2),
        (3, 0),
        (1, 4),
        (4, 4),
        (2, 0),
      ]) {
        final move = planMove(tracks, from, to);
        if (move == null) continue;
        tracks = applyMove(tracks, move);
        final positions = tracks.map((t) => t.position).toList();
        expect(positions, [...positions]..sort(), reason: '$from -> $to');
      }
    });

    test('the old list is not changed', () {
      final tracks = _songs();

      applyMove(tracks, planMove(tracks, 0, 3)!);

      expect(_order(tracks), 'ABCD');
      expect(tracks.first.position, 1000.0);
    });

    test('to the end and back to the top gives the first order again', () {
      final tracks = _songs();
      final away = applyMove(tracks, planMove(tracks, 0, 3)!);

      final back = applyMove(away, planMove(away, 3, 0)!);

      expect(_order(back), 'ABCD');
    });
  });
}
