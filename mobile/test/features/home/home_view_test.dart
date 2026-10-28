import 'package:app/data/event_room.dart';
import 'package:app/data/playlist.dart';
import 'package:app/features/home/home_view.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime(2026, 10, 27, 20);

EventRoom _room(
  String id, {
  Duration? startsIn,
  Duration? endsIn,
  int tracks = 0,
  Duration madeAgo = const Duration(days: 1),
  bool made = true,
}) => EventRoom(
  id: id,
  title: id,
  creatorId: 'u-1',
  creatorName: 'Alice',
  isPublic: true,
  windowStart: startsIn == null ? null : _now.add(startsIn),
  windowEnd: endsIn == null ? null : _now.add(endsIn),
  tracksCount: tracks,
  createdAt: made ? _now.subtract(madeAgo) : null,
);

List<String> _ids(List<EventRoom> rooms) => [for (final r in rooms) r.id];

PlaylistTrack _song(String id, {String artist = 'Artist', String? preview}) =>
    PlaylistTrack(
      id: 'row-$id',
      trackId: id,
      title: 'Song $id',
      artist: artist,
      artworkUrl: 'https://example.com/$id.jpg',
      previewUrl: preview,
      durationSec: 30,
    );

Playlist _playlist(
  String id, {
  bool public = true,
  DateTime? updated,
  DateTime? made,
  List<PlaylistTrack> tracks = const [],
}) => Playlist(
  id: id,
  title: id,
  creatorName: 'Bob Dylan',
  isPublic: public,
  tracks: tracks,
  updatedAt: updated,
  createdAt: made,
);

void main() {
  group('the live rooms', () {
    test(
      'a room is live inside its window, or always when it has no window',
      () {
        final view = HomeView(
          now: _now,
          events: [
            _room('no-window'),
            _room(
              'inside',
              startsIn: const Duration(hours: -1),
              endsIn: const Duration(hours: 1),
            ),
            _room('soon', startsIn: const Duration(minutes: 15)),
            _room(
              'over',
              startsIn: const Duration(hours: -3),
              endsIn: const Duration(hours: -1),
            ),
          ],
        );

        expect(_ids(view.live), ['no-window', 'inside']);
      },
    );

    test(
      'the list given is copied: a change to it later does not change the view',
      () {
        final events = [_room('a')];
        final view = HomeView(events: events, now: _now);
        events.add(_room('b'));

        expect(_ids(view.events), ['a']);
        expect(() => view.events.add(_room('c')), throwsUnsupportedError);
      },
    );
  });

  group('the beacon', () {
    test('the live room that went live last: the start of its window, else when it was made', () {
      final view = HomeView(
        now: _now,
        events: [
          _room('started-2h', startsIn: const Duration(hours: -2)),
          // No window: it went live when it was made, 30 minutes ago.
          _room('made-30m', madeAgo: const Duration(minutes: 30)),
          _room('started-1h', startsIn: const Duration(hours: -1)),
          _room('later', startsIn: const Duration(minutes: 5)),
        ],
      );

      expect(view.beacon?.id, 'made-30m');
    });

    test('the same time: the first one stays', () {
      final view = HomeView(
        now: _now,
        events: [
          _room('first', startsIn: const Duration(hours: -1)),
          _room('second', startsIn: const Duration(hours: -1)),
        ],
      );

      expect(view.beacon?.id, 'first');
    });

    test('a room with no window and no date counts as the oldest', () {
      final view = HomeView(
        now: _now,
        events: [
          _room('no-date', made: false),
          _room('dated', madeAgo: const Duration(days: 300)),
        ],
      );

      expect(view.beacon?.id, 'dated');
    });

    test('no live room: no beacon', () {
      final view = HomeView(
        now: _now,
        events: [_room('later', startsIn: const Duration(hours: 1))],
      );

      expect(view.beacon, isNull);
      expect(HomeView(events: const [], now: _now).beacon, isNull);
    });
  });

  group('the busiest', () {
    test('the live room with the most songs', () {
      final view = HomeView(
        now: _now,
        events: [
          _room('two', tracks: 2),
          _room('nine', tracks: 9),
          _room('later-thirty', tracks: 30, startsIn: const Duration(hours: 1)),
          _room('five', tracks: 5),
        ],
      );

      expect(view.busiest?.id, 'nine');
    });

    test('the same number of songs: the one that went live last', () {
      final view = HomeView(
        now: _now,
        events: [
          _room('old', tracks: 4, startsIn: const Duration(hours: -3)),
          _room('new', tracks: 4, startsIn: const Duration(hours: -1)),
          _room('older', tracks: 4, startsIn: const Duration(hours: -5)),
        ],
      );

      expect(view.busiest?.id, 'new');
    });

    test('the same number and the same time: the first one stays', () {
      final view = HomeView(
        now: _now,
        events: [
          _room('first', tracks: 4, startsIn: const Duration(hours: -1)),
          _room('second', tracks: 4, startsIn: const Duration(hours: -1)),
        ],
      );

      expect(view.busiest?.id, 'first');
    });

    test('a room with no song is never the busiest; one song is enough', () {
      expect(HomeView(now: _now, events: [_room('empty')]).busiest, isNull);
      expect(
        HomeView(
          now: _now,
          events: [_room('empty'), _room('one', tracks: 1)],
        ).busiest?.id,
        'one',
      );
    });
  });

  group('the curated rooms', () {
    test(
      'the live ones first (the newest first), then the soonest; 2 at most',
      () {
        final view = HomeView(
          now: _now,
          events: [
            _room('in-2h', startsIn: const Duration(hours: 2)),
            _room('live-old', madeAgo: const Duration(days: 3)),
            _room('in-15m', startsIn: const Duration(minutes: 15)),
            _room('live-new', madeAgo: const Duration(hours: 1)),
          ],
        );

        expect(_ids(view.curated), ['live-new', 'live-old']);
        expect(HomeView.curatedLimit, 2);
      },
    );

    test('without live rooms: the one that starts the soonest first, and a room that is over is not there', () {
      final view = HomeView(
        now: _now,
        events: [
          _room(
            'over',
            startsIn: const Duration(hours: -3),
            endsIn: const Duration(hours: -1),
          ),
          _room('in-2h', startsIn: const Duration(hours: 2)),
          _room('in-15m', startsIn: const Duration(minutes: 15)),
          _room('in-1d', startsIn: const Duration(days: 1)),
        ],
      );

      expect(_ids(view.curated), ['in-15m', 'in-2h']);
    });

    test('one live room and rooms to come: the live one, then the soonest', () {
      final view = HomeView(
        now: _now,
        events: [
          _room('in-2h', startsIn: const Duration(hours: 2)),
          _room('in-15m', startsIn: const Duration(minutes: 15)),
          _room('live', startsIn: const Duration(minutes: -5)),
        ],
      );

      expect(_ids(view.curated), ['live', 'in-15m']);
    });

    test('two rooms that start at the same time: the newest first', () {
      final view = HomeView(
        now: _now,
        events: [
          _room(
            'old',
            startsIn: const Duration(hours: 1),
            madeAgo: const Duration(days: 5),
          ),
          _room(
            'new',
            startsIn: const Duration(hours: 1),
            madeAgo: const Duration(days: 1),
          ),
        ],
      );

      expect(_ids(view.curated), ['new', 'old']);
    });

    test('a room whose end is now is still there (it ends after now)', () {
      final view = HomeView(
        now: _now,
        events: [
          _room(
            'ends-now',
            startsIn: const Duration(hours: -1),
            endsIn: Duration.zero,
          ),
        ],
      );

      expect(_ids(view.curated), ['ends-now']);
      expect(_ids(view.live), ['ends-now']);
    });

    test('no room: an empty list', () {
      expect(HomeView(events: const [], now: _now).curated, isEmpty);
    });
  });

  group('the words of the badge', () {
    test('Live for a live room', () {
      expect(badgeTimeText(_room('live'), _now), 'Live');
    });

    test('the time until it starts, without Starts', () {
      expect(
        badgeTimeText(_room('a', startsIn: const Duration(minutes: 15)), _now),
        'in 15m',
      );
      expect(
        badgeTimeText(
          _room('b', startsIn: const Duration(hours: 2, minutes: 10)),
          _now,
        ),
        'in 2h 10m',
      );
      expect(
        badgeTimeText(_room('c', startsIn: const Duration(days: 3)), _now),
        'in 3d',
      );
    });

    test('a room that is over says Ended', () {
      expect(
        badgeTimeText(
          _room(
            'over',
            startsIn: const Duration(hours: -3),
            endsIn: const Duration(hours: -1),
          ),
          _now,
        ),
        'Ended',
      );
    });
  });

  group('the taste picks', () {
    test('only the public playlists, the newest change first', () {
      final picks = tastePicks([
        _playlist('old', updated: DateTime.utc(2026, 10, 1)),
        _playlist(
          'private',
          public: false,
          updated: DateTime.utc(2026, 10, 26),
        ),
        _playlist('new', updated: DateTime.utc(2026, 10, 25)),
        _playlist('mid', updated: DateTime.utc(2026, 10, 10)),
      ]);

      expect([for (final p in picks) p.id], ['new', 'mid', 'old']);
    });

    test('no change: the time it was made; no date at all: the last', () {
      final picks = tastePicks([
        _playlist('no-date'),
        _playlist('made', made: DateTime.utc(2026, 10, 20)),
        _playlist(
          'changed',
          made: DateTime.utc(2026, 1, 1),
          updated: DateTime.utc(2026, 10, 21),
        ),
      ]);

      expect([for (final p in picks) p.id], ['changed', 'made', 'no-date']);
    });

    test('6 at most', () {
      final picks = tastePicks([
        for (var i = 1; i <= 8; i++)
          _playlist('p$i', updated: DateTime.utc(2026, 10, i)),
      ]);

      expect(
        [for (final p in picks) p.id],
        ['p8', 'p7', 'p6', 'p5', 'p4', 'p3'],
      );
    });

    test('none: an empty list', () {
      expect(tastePicks(const []), isEmpty);
      expect(tastePicks([_playlist('private', public: false)]), isEmpty);
    });
  });

  group('the line under a taste card', () {
    test('the first two artists, each once', () {
      final playlist = _playlist(
        'p',
        tracks: [
          _song('1', artist: 'HOME'),
          _song('2', artist: 'HOME'),
          _song('3', artist: 'M83'),
          _song('4', artist: 'deadmau5'),
        ],
      );

      expect(tasteLine(playlist), 'HOME, M83');
    });

    test('one artist: only that name', () {
      expect(
        tasteLine(_playlist('p', tracks: [_song('1', artist: 'Daft Punk')])),
        'Daft Punk',
      );
    });

    test(
      'an artist with no name is skipped, and spaces around a name are cut',
      () {
        final playlist = _playlist(
          'p',
          tracks: [
            _song('1', artist: '  '),
            _song('2', artist: ' Cleo Sol '),
            _song('3', artist: 'Cleo Sol'),
            _song('4', artist: 'Joy Oladokun'),
          ],
        );

        expect(tasteLine(playlist), 'Cleo Sol, Joy Oladokun');
      },
    );

    test('no song (or no name): Curated by and the name of the creator', () {
      expect(tasteLine(_playlist('p')), 'Curated by Bob Dylan');
      expect(
        tasteLine(_playlist('p', tracks: [_song('1', artist: '')])),
        'Curated by Bob Dylan',
      );
    });
  });

  group('the first song that plays', () {
    test('the first song with a preview, as a song for the player', () {
      final song = firstPlayable(
        _playlist(
          'p',
          tracks: [
            _song('1'),
            _song('2', preview: ''),
            _song('3', artist: 'M83', preview: 'https://example.com/3.mp3'),
            _song('4', preview: 'https://example.com/4.mp3'),
          ],
        ),
      );

      expect(song, isNotNull);
      expect(
        (
          song!.id,
          song.title,
          song.artist,
          song.artworkUrl,
          song.durationSec,
          song.previewUrl,
        ),
        (
          '3',
          'Song 3',
          'M83',
          'https://example.com/3.jpg',
          30,
          'https://example.com/3.mp3',
        ),
      );
    });

    test('no song with a preview: null', () {
      expect(
        firstPlayable(
          _playlist(
            'p',
            tracks: [
              _song('1'),
              _song('2', preview: ''),
            ],
          ),
        ),
        isNull,
      );
      expect(firstPlayable(_playlist('p')), isNull);
    });
  });
}
