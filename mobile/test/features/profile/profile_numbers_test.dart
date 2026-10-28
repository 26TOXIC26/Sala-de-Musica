import 'package:app/data/event_room.dart';
import 'package:app/data/playlist.dart';
import 'package:app/features/playlists/playlist_text.dart';
import 'package:app/features/profile/profile_numbers.dart';
import 'package:flutter_test/flutter_test.dart';

const _me = 'u-me';

EventRoom _room(String id, {String creator = _me}) => EventRoom(
  id: id,
  title: id,
  creatorId: creator,
  creatorName: creator,
  isPublic: true,
);

PlaylistTrack _song(String id, {String artist = 'Artist'}) => PlaylistTrack(
  id: 'row-$id',
  trackId: id,
  title: 'Song $id',
  artist: artist,
);

Playlist _crate(
  String id, {
  String creator = _me,
  bool public = true,
  DateTime? updated,
  DateTime? made,
  String description = '',
  List<PlaylistTrack> tracks = const [],
}) => Playlist(
  id: id,
  title: id,
  creatorId: creator,
  isPublic: public,
  description: description,
  tracks: tracks,
  updatedAt: updated,
  createdAt: made,
);

List<String> _ids(List<Playlist> list) => [for (final p in list) p.id];

void main() {
  group('the rooms hosted', () {
    test('the rooms the user made, and not the others', () {
      expect(
        roomsHosted([
          _room('a'),
          _room('b', creator: 'u-other'),
          _room('c'),
        ], _me),
        2,
      );
    });

    test('none: 0', () {
      expect(roomsHosted(const [], _me), 0);
      expect(roomsHosted([_room('a', creator: 'u-other')], _me), 0);
    });
  });

  group('the crates', () {
    test('the playlists the user made (public and private), the newest change first', () {
      final crates = myCrates([
        _crate('old', updated: DateTime.utc(2026, 10, 1)),
        _crate(
          'theirs',
          creator: 'u-other',
          updated: DateTime.utc(2026, 10, 27),
        ),
        _crate('private', public: false, updated: DateTime.utc(2026, 10, 20)),
        _crate('new', updated: DateTime.utc(2026, 10, 25)),
      ], _me);

      expect(_ids(crates), ['new', 'private', 'old']);
    });

    test('no change: the time it was made; no date at all: the last', () {
      final crates = myCrates([
        _crate('no-date'),
        _crate('made', made: DateTime.utc(2026, 10, 20)),
        _crate(
          'changed',
          made: DateTime.utc(2026, 1, 1),
          updated: DateTime.utc(2026, 10, 21),
        ),
      ], _me);

      expect(_ids(crates), ['changed', 'made', 'no-date']);
    });

    test('the shared crates are the public ones the user made', () {
      final playlists = [
        _crate('a'),
        _crate('b', public: false),
        _crate('c'),
        _crate('d', creator: 'u-other'),
      ];

      expect(sharedCrates(playlists, _me), 2);
      expect(sharedCrates(const [], _me), 0);
    });
  });

  group('the line under a crate', () {
    test('the first line of the description', () {
      expect(
        crateLine(
          _crate(
            'p',
            description: '\n  Analog Modular & Drone \nmore',
            tracks: [_song('1')],
          ),
        ),
        'Analog Modular & Drone',
      );
    });

    test('no description: the first two artists, each once', () {
      final playlist = _crate(
        'p',
        tracks: [
          _song('1', artist: 'HOME'),
          _song('2', artist: 'HOME'),
          _song('3', artist: ' M83 '),
          _song('4', artist: 'deadmau5'),
        ],
      );

      expect(crateLine(playlist), 'HOME, M83');
    });

    test('no description and no song: No songs yet', () {
      expect(crateLine(_crate('p')), 'No songs yet');
      expect(
        crateLine(_crate('p', tracks: [_song('1', artist: '  ')])),
        'No songs yet',
      );
    });
  });

  group('the first artists', () {
    test('as many as asked, each once, in the order of the songs', () {
      final playlist = _crate(
        'p',
        tracks: [
          _song('1', artist: 'A'),
          _song('2', artist: ''),
          _song('3', artist: 'A'),
          _song('4', artist: 'B'),
          _song('5', artist: 'C'),
        ],
      );

      expect(firstArtists(playlist), ['A', 'B']);
      expect(firstArtists(playlist, count: 3), ['A', 'B', 'C']);
      expect(firstArtists(playlist, count: 1), ['A']);
      expect(firstArtists(_crate('empty')), isEmpty);
    });
  });
}
