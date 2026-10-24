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
}
