import 'package:app/data/playlist.dart';
import 'package:app/features/playlists/playlist_text.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_backend.dart';

// The words and the pictures that a playlist gives to a card (mini phase 5.6).

Playlist _playlist({
  int? tracksCount,
  String? description = '',
  String updatedAt = '2026-10-26T11:58:00Z',
  List<Map<String, Object?>>? tracks,
}) {
  return Playlist.fromAnswer(
    samplePlaylist(
      tracksCount: tracksCount,
      description: description,
      updatedAt: updatedAt,
      tracks: tracks,
    ),
  )!;
}

String _url(ImageProvider? image) => (image! as NetworkImage).url;

void main() {
  group('tracksCountText', () {
    test('1 track, 0 tracks, 28 tracks', () {
      expect(tracksCountText(1), '1 track');
      expect(tracksCountText(0), '0 tracks');
      expect(tracksCountText(2), '2 tracks');
      expect(tracksCountText(28), '28 tracks');
    });
  });

  group('playlistMetricsText', () {
    test('the number of songs and the length, short: 42 tracks · 2h 10m', () {
      final playlist = _playlist(
        tracksCount: 42,
        tracks: [samplePlaylistTrack(duration: 7800)],
      );

      expect(playlistMetricsText(playlist), '42 tracks · 2h 10m');
    });

    test('the length is the sum of the songs, rounded to the minute', () {
      final playlist = _playlist(
        tracks: [
          samplePlaylistTrack(id: 'a', duration: 240),
          samplePlaylistTrack(id: 'b', duration: 243),
          samplePlaylistTrack(id: 'c', duration: 630),
        ],
      );

      expect(playlistMetricsText(playlist), '3 tracks · 19m');
    });

    test('songs with no length: only the count', () {
      final playlist = _playlist(tracks: [samplePlaylistTrack(duration: 0)]);

      expect(playlistMetricsText(playlist), '1 track');
    });

    test('a length of a few seconds is still a length (1m)', () {
      final playlist = _playlist(tracks: [samplePlaylistTrack(duration: 3)]);

      expect(playlistMetricsText(playlist), '1 track · 1m');
    });

    test('no songs: 0 tracks', () {
      expect(playlistMetricsText(_playlist(tracks: [])), '0 tracks');
    });
  });

  group('playlistLine', () {
    test('the description', () {
      expect(
        playlistLine(_playlist(description: 'Acoustic · Solo')),
        'Acoustic · Solo',
      );
    });

    test('only the first line that has words', () {
      expect(
        playlistLine(_playlist(description: '\n  \n First line \nSecond')),
        'First line',
      );
    });

    test('no description: no line', () {
      expect(playlistLine(_playlist(description: '')), isNull);
      expect(playlistLine(_playlist(description: ' \n ')), isNull);
      expect(playlistLine(_playlist(description: null)), isNull);
    });
  });

  group('editedAgoText', () {
    final now = DateTime.utc(2026, 10, 26, 12);

    test('Edited 2m ago', () {
      expect(editedAgoText(_playlist(), now), 'Edited 2m ago');
    });

    test('hours, days and weeks', () {
      expect(
        editedAgoText(_playlist(updatedAt: '2026-10-26T09:00:00Z'), now),
        'Edited 3h ago',
      );
      expect(
        editedAgoText(_playlist(updatedAt: '2026-10-24T12:00:00Z'), now),
        'Edited 2d ago',
      );
      expect(
        editedAgoText(_playlist(updatedAt: '2026-10-05T12:00:00Z'), now),
        'Edited 3w ago',
      );
    });

    test('just now is written in small letters', () {
      expect(
        editedAgoText(_playlist(updatedAt: '2026-10-26T11:59:40Z'), now),
        'Edited just now',
      );
    });

    test('a playlist with no time has no words', () {
      expect(editedAgoText(Playlist.fromAnswer({'id': 'p'})!, now), isNull);
    });
  });

  group('the covers', () {
    final songs = [
      samplePlaylistTrack(id: 'a'),
      samplePlaylistTrack(id: 'b', art: 'https://img.test/b.jpg'),
      samplePlaylistTrack(id: 'c', art: 'https://img.test/c.jpg'),
      samplePlaylistTrack(id: 'd'),
      samplePlaylistTrack(id: 'e', art: 'https://img.test/e.jpg'),
    ];

    test('a card picture is the cover of the first song that has one', () {
      expect(
        _url(playlistCover(_playlist(tracks: songs))),
        'https://img.test/b.jpg',
      );
    });

    test('no cover at all: no picture (the card draws the music note)', () {
      expect(playlistCover(_playlist(tracks: [samplePlaylistTrack()])), isNull);
      expect(playlistCover(_playlist(tracks: [])), isNull);
    });

    test(
      'the big card has the covers of the first 4 songs, in order, with null '
      'for a song with no cover',
      () {
        final covers = playlistCovers(_playlist(tracks: songs));

        expect(covers, hasLength(4));
        expect(covers[0], isNull);
        expect(_url(covers[1]), 'https://img.test/b.jpg');
        expect(_url(covers[2]), 'https://img.test/c.jpg');
        expect(covers[3], isNull);
      },
    );

    test('fewer than 4 songs: fewer covers (the collage fills the rest)', () {
      expect(
        playlistCovers(_playlist(tracks: songs.take(2).toList())),
        hasLength(2),
      );
      expect(playlistCovers(_playlist(tracks: [])), isEmpty);
    });
  });
}
