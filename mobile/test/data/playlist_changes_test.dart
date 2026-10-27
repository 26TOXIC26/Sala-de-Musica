import 'package:app/data/playlist_changes.dart';
import 'package:flutter_test/flutter_test.dart';

// What the owner changed in the sheet *Playlist settings* (mini phase 5.14).

void main() {
  test('nothing changed is empty and sends nothing', () {
    const changes = PlaylistChanges();

    expect(changes.isEmpty, isTrue);
    expect(changes.toJson(), isEmpty);
  });

  test('each field alone makes it not empty, and is the only thing sent', () {
    expect(const PlaylistChanges(title: 'New').isEmpty, isFalse);
    expect(const PlaylistChanges(title: 'New').toJson(), {'title': 'New'});
    expect(const PlaylistChanges(description: 'Words').isEmpty, isFalse);
    expect(const PlaylistChanges(description: 'Words').toJson(), {
      'description': 'Words',
    });
    expect(const PlaylistChanges(isPublic: false).isEmpty, isFalse);
    expect(const PlaylistChanges(isPublic: false).toJson(), {
      'is_public': false,
    });
    expect(const PlaylistChanges(requiresLicense: true).isEmpty, isFalse);
    expect(const PlaylistChanges(requiresLicense: true).toJson(), {
      'requires_license': true,
    });
  });

  test(
    'a switch that is turned off is sent (false is a change, not nothing)',
    () {
      expect(const PlaylistChanges(isPublic: false).toJson(), {
        'is_public': false,
      });
      expect(const PlaylistChanges(requiresLicense: false).toJson(), {
        'requires_license': false,
      });
      expect(const PlaylistChanges(requiresLicense: false).isEmpty, isFalse);
    },
  );

  test('the words are sent without the spaces around them', () {
    const changes = PlaylistChanges(
      title: '  Late Night  ',
      description: '\n Slow synths \n',
    );

    expect(changes.toJson(), {
      'title': 'Late Night',
      'description': 'Slow synths',
    });
  });

  test(
    'a description with no words is sent as an empty text (it clears it)',
    () {
      expect(const PlaylistChanges(description: '   ').toJson(), {
        'description': '',
      });
      expect(const PlaylistChanges(description: '').isEmpty, isFalse);
    },
  );

  test('everything at once', () {
    const changes = PlaylistChanges(
      title: 'A',
      description: 'B',
      isPublic: true,
      requiresLicense: true,
    );

    expect(changes.toJson(), {
      'title': 'A',
      'description': 'B',
      'is_public': true,
      'requires_license': true,
    });
  });
}
