import 'package:app/data/track.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const track = Track(
    id: '1',
    title: 'Get Lucky',
    artist: 'Daft Punk',
    album: 'Random Access Memories',
    artworkUrl: 'https://example.com/a.jpg',
    durationSec: 369,
    previewUrl: 'https://example.com/p.mp3',
  );

  test('the second line is the artist, a dot and the album', () {
    expect(track.artistAndAlbum, 'Daft Punk · Random Access Memories');
  });

  test('a song with no album shows only the artist', () {
    expect(
      const Track(id: '2', title: 'x', artist: 'M83').artistAndAlbum,
      'M83',
    );
  });

  test('the cover, the length and the preview are optional', () {
    const bare = Track(id: '3', title: 't', artist: 'a');
    expect(bare.artworkUrl, isNull);
    expect(bare.previewUrl, isNull);
    expect(bare.durationSec, 0);
    expect(bare.album, '');
  });

  test('two songs with the same content are equal, and each field counts', () {
    const same = Track(
      id: '1',
      title: 'Get Lucky',
      artist: 'Daft Punk',
      album: 'Random Access Memories',
      artworkUrl: 'https://example.com/a.jpg',
      durationSec: 369,
      previewUrl: 'https://example.com/p.mp3',
    );
    expect(track, same);
    expect(track.hashCode, same.hashCode);
    Track other({
      String id = '1',
      String title = 'Get Lucky',
      String artist = 'Daft Punk',
      String album = 'Random Access Memories',
      String? artworkUrl = 'https://example.com/a.jpg',
      int durationSec = 369,
      String? previewUrl = 'https://example.com/p.mp3',
    }) => Track(
      id: id,
      title: title,
      artist: artist,
      album: album,
      artworkUrl: artworkUrl,
      durationSec: durationSec,
      previewUrl: previewUrl,
    );
    expect(track, isNot(other(id: '2')));
    expect(track, isNot(other(title: 'x')));
    expect(track, isNot(other(artist: 'x')));
    expect(track, isNot(other(album: 'x')));
    expect(track, isNot(other(artworkUrl: null)));
    expect(track, isNot(other(durationSec: 1)));
    expect(track, isNot(other(previewUrl: null)));
  });

  test('toString names the song', () {
    expect(track.toString(), 'Track(1, Get Lucky)');
  });

  group('fromAnswer (a row of GET music/search/)', () {
    Map<String, Object?> row([Map<String, Object?> more = const {}]) => {
      'track_id': '67238732',
      'title': 'Instant Crush',
      'artist': 'Daft Punk',
      'album': 'Random Access Memories',
      'album_art_url': 'https://cdn.example.com/a.jpg',
      'duration_sec': 337,
      'preview_audio_url': 'https://cdn.example.com/p.mp3',
      ...more,
    };

    test('a whole row', () {
      final song = Track.fromAnswer(row())!;

      expect(song.id, '67238732');
      expect(song.title, 'Instant Crush');
      expect(song.artist, 'Daft Punk');
      expect(song.album, 'Random Access Memories');
      expect(song.artworkUrl, 'https://cdn.example.com/a.jpg');
      expect(song.durationSec, 337);
      expect(song.previewUrl, 'https://cdn.example.com/p.mp3');
    });

    test('the texts lose the spaces around them', () {
      final song = Track.fromAnswer(
        row({
          'track_id': ' 7 ',
          'title': '  Get Lucky ',
          'artist': ' Daft Punk ',
          'album': ' RAM ',
          'album_art_url': ' https://x/a.jpg ',
          'preview_audio_url': ' https://x/p.mp3 ',
        }),
      )!;

      expect(song.id, '7');
      expect(song.title, 'Get Lucky');
      expect(song.artist, 'Daft Punk');
      expect(song.album, 'RAM');
      expect(song.artworkUrl, 'https://x/a.jpg');
      expect(song.previewUrl, 'https://x/p.mp3');
    });

    test('a number as id is read as a text', () {
      expect(Track.fromAnswer(row({'track_id': 42}))!.id, '42');
    });

    test('no id (or an empty one, or another type) is not a song', () {
      expect(Track.fromAnswer({'title': 'x'}), isNull);
      expect(Track.fromAnswer(row({'track_id': ''})), isNull);
      expect(Track.fromAnswer(row({'track_id': '  '})), isNull);
      expect(Track.fromAnswer(row({'track_id': null})), isNull);
      expect(Track.fromAnswer(row({'track_id': true})), isNull);
    });

    test('something that is not a map is not a song', () {
      expect(Track.fromAnswer(null), isNull);
      expect(Track.fromAnswer('hello'), isNull);
      expect(Track.fromAnswer([1]), isNull);
    });

    test('no title and no artist: Untitled and Unknown artist', () {
      final song = Track.fromAnswer({'track_id': '1'})!;

      expect(song.title, 'Untitled');
      expect(song.artist, 'Unknown artist');
      expect(song.album, '');
    });

    test('a blank title and artist count as missing', () {
      final song = Track.fromAnswer(row({'title': '  ', 'artist': ''}))!;

      expect(song.title, 'Untitled');
      expect(song.artist, 'Unknown artist');
    });

    test('an empty cover or an empty preview is null (Deezer has no preview '
        'for some songs)', () {
      final song = Track.fromAnswer(
        row({'album_art_url': '', 'preview_audio_url': ''}),
      )!;

      expect(song.artworkUrl, isNull);
      expect(song.previewUrl, isNull);
    });

    test('a missing cover and a missing preview are null too', () {
      final song = Track.fromAnswer({'track_id': '1', 'title': 't'})!;

      expect(song.artworkUrl, isNull);
      expect(song.previewUrl, isNull);
    });

    test('the length: a number is kept (a decimal is cut), a negative number '
        'or another type is 0', () {
      expect(Track.fromAnswer(row({'duration_sec': 61.9}))!.durationSec, 61);
      expect(Track.fromAnswer(row({'duration_sec': 0}))!.durationSec, 0);
      expect(Track.fromAnswer(row({'duration_sec': -5}))!.durationSec, 0);
      expect(Track.fromAnswer(row({'duration_sec': '300'}))!.durationSec, 0);
      expect(Track.fromAnswer(row({'duration_sec': null}))!.durationSec, 0);
      expect(Track.fromAnswer({'track_id': '1'})!.durationSec, 0);
    });

    test('values of the wrong type are ignored', () {
      final song = Track.fromAnswer(
        row({
          'title': 5,
          'artist': ['x'],
          'album': 7,
          'album_art_url': 3,
          'preview_audio_url': {},
        }),
      )!;

      expect(song.title, 'Untitled');
      expect(song.artist, 'Unknown artist');
      expect(song.album, '');
      expect(song.artworkUrl, isNull);
      expect(song.previewUrl, isNull);
    });
  });
}
