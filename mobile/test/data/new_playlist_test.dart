import 'package:app/data/new_playlist.dart';
import 'package:flutter_test/flutter_test.dart';

// The body of `POST playlists/` (mini phase 5.7).

void main() {
  test('a playlist with everything: the names of the backend', () {
    const playlist = NewPlaylist(
      title: 'Late Night Synthesis',
      description: 'Set the mood',
      isPublic: false,
      requiresLicense: true,
    );

    expect(playlist.toJson(), {
      'title': 'Late Night Synthesis',
      'description': 'Set the mood',
      'is_public': false,
      'requires_license': true,
    });
  });

  test('the defaults: public, and everybody can edit', () {
    const playlist = NewPlaylist(title: 'T');

    expect(playlist.isPublic, isTrue);
    expect(playlist.requiresLicense, isFalse);
    expect(playlist.description, '');
    expect(playlist.toJson()['is_public'], true);
    expect(playlist.toJson()['requires_license'], false);
  });

  test('the title and the description are sent without the spaces around', () {
    const playlist = NewPlaylist(title: '  Name  ', description: '  Words \n');

    expect(playlist.toJson()['title'], 'Name');
    expect(playlist.toJson()['description'], 'Words');
  });

  test('a description with no words is left out', () {
    expect(
      const NewPlaylist(title: 'T').toJson().containsKey('description'),
      isFalse,
    );
    expect(
      const NewPlaylist(
        title: 'T',
        description: ' \n ',
      ).toJson().containsKey('description'),
      isFalse,
    );
  });
}
