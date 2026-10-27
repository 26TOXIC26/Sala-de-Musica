import 'package:app/data/playlist.dart';
import 'package:app/features/playlists/library_view.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_backend.dart';

// How the Library sorts the playlists into its sections (mini phase 5.6): mine, shared, the
// library, the public ones, the newest first, and the playlist of the big card.

Playlist _playlist(
  String id, {
  String? title,
  String? role = 'OWNER',
  String? updated = '2026-10-20T10:00:00Z',
  bool isPublic = true,
  int members = 1,
}) {
  final row = samplePlaylist(
    id: id,
    title: title ?? 'Playlist $id',
    myRole: role,
    isPublic: isPublic,
    members: members,
    tracks: [],
  );
  if (updated == null) {
    row.remove('updated_at');
  } else {
    row['updated_at'] = updated;
  }
  return Playlist.fromAnswer(row)!;
}

List<String> _ids(List<Playlist> list) => [for (final p in list) p.id];

void main() {
  group('LibraryTab', () {
    test('four tabs, in the order and with the words of Figma', () {
      expect(LibraryTab.values.map((tab) => tab.label), [
        'Your Playlists',
        'Shared With You',
        'Recently Edited',
        'Public Crates',
      ]);
      expect(LibraryTab.yours.index, 0);
    });
  });

  group('the sections', () {
    test('nothing: every section is empty and there is no big card', () {
      final view = LibraryView([]);

      expect(view.mine, isEmpty);
      expect(view.shared, isEmpty);
      expect(view.library, isEmpty);
      expect(view.recent, isEmpty);
      expect(view.public, isEmpty);
      expect(view.featured, isNull);
      expect(view.libraryCount, 0);
      expect(view.collaborativeCount, 0);
    });

    test('mine is OWNER, shared is EDITOR or VIEWER', () {
      final view = LibraryView([
        _playlist('own'),
        _playlist('edit', role: 'EDITOR'),
        _playlist('view', role: 'VIEWER'),
        _playlist('see', role: null),
      ]);

      expect(_ids(view.mine), ['own']);
      expect(_ids(view.shared).toSet(), {'edit', 'view'});
    });

    test('the library is mine and shared; a playlist that is only seen is not '
        'in it', () {
      final view = LibraryView([
        _playlist('own'),
        _playlist('edit', role: 'EDITOR'),
        _playlist('see', role: null),
      ]);

      expect(_ids(view.library).toSet(), {'own', 'edit'});
      expect(_ids(view.recent), _ids(view.library));
      expect(view.libraryCount, 2);
    });

    test('public is every public playlist: mine, shared, and the ones that are '
        'only seen; a private one is not', () {
      final view = LibraryView([
        _playlist('own'),
        _playlist('own-private', isPublic: false),
        _playlist('edit', role: 'EDITOR'),
        _playlist('see', role: null),
        _playlist('see-private', role: null, isPublic: false),
      ]);

      expect(_ids(view.public).toSet(), {'own', 'edit', 'see'});
    });

    test('collaborative: the playlists of the library that have more than one '
        'person', () {
      final view = LibraryView([
        _playlist('solo', members: 1),
        _playlist('duo', members: 2),
        _playlist('crowd', role: 'EDITOR', members: 5),
        _playlist('seen', role: null, members: 9),
      ]);

      expect(view.libraryCount, 3);
      expect(view.collaborativeCount, 2);
    });
  });

  group('the order', () {
    test('the newest edit first, in every section', () {
      final view = LibraryView([
        _playlist('old', updated: '2026-10-01T10:00:00Z'),
        _playlist('new', updated: '2026-10-25T10:00:00Z'),
        _playlist('mid', updated: '2026-10-10T10:00:00Z'),
        _playlist(
          'shared-old',
          role: 'EDITOR',
          updated: '2026-10-02T10:00:00Z',
        ),
        _playlist(
          'shared-new',
          role: 'VIEWER',
          updated: '2026-10-26T10:00:00Z',
        ),
      ]);

      expect(_ids(view.mine), ['new', 'mid', 'old']);
      expect(_ids(view.shared), ['shared-new', 'shared-old']);
      expect(_ids(view.library), [
        'shared-new',
        'new',
        'mid',
        'shared-old',
        'old',
      ]);
      expect(_ids(view.public), _ids(view.library));
    });

    test(
      'the same time: by title (capital letters do not count), then by id',
      () {
        final view = LibraryView([
          _playlist('3', title: 'beta'),
          _playlist('2', title: 'Beta'),
          _playlist('1', title: 'Alpha'),
        ]);

        expect(_ids(view.mine), ['1', '2', '3']);
      },
    );

    test('a playlist with no time comes after the ones that have one', () {
      final view = LibraryView([
        _playlist('none', title: 'A', updated: null),
        _playlist('dated', title: 'Z', updated: '2020-01-01T00:00:00Z'),
      ]);

      expect(_ids(view.mine), ['dated', 'none']);
    });

    test('the order does not depend on the order of the answer', () {
      final rows = [
        _playlist('a', updated: '2026-10-01T10:00:00Z'),
        _playlist('b', updated: '2026-10-02T10:00:00Z'),
        _playlist('c', updated: '2026-10-03T10:00:00Z'),
      ];

      expect(_ids(LibraryView(rows).mine), ['c', 'b', 'a']);
      expect(_ids(LibraryView(rows.reversed.toList()).mine), ['c', 'b', 'a']);
    });
  });

  group('the big card (featured)', () {
    test('is the newest playlist of the library that the user can edit', () {
      final view = LibraryView([
        _playlist('old', updated: '2026-10-01T10:00:00Z'),
        _playlist('new', role: 'EDITOR', updated: '2026-10-25T10:00:00Z'),
      ]);

      expect(view.featured?.id, 'new');
    });

    test('a viewer cannot edit: a newer playlist as a viewer is skipped', () {
      final view = LibraryView([
        _playlist('mine', updated: '2026-10-01T10:00:00Z'),
        _playlist('read-only', role: 'VIEWER', updated: '2026-10-25T10:00:00Z'),
      ]);

      expect(view.featured?.id, 'mine');
    });

    test('a user with only viewer roles has no big card', () {
      expect(
        LibraryView([_playlist('read-only', role: 'VIEWER')]).featured,
        isNull,
      );
    });

    test('a playlist that is only seen is never the big card', () {
      expect(LibraryView([_playlist('seen', role: null)]).featured, isNull);
    });

    test('the lists of the first tab do not repeat it', () {
      final view = LibraryView([
        _playlist('big', updated: '2026-10-25T10:00:00Z'),
        _playlist('other', updated: '2026-10-01T10:00:00Z'),
        _playlist('shared', role: 'EDITOR', updated: '2026-10-02T10:00:00Z'),
      ]);

      expect(view.featured?.id, 'big');
      expect(_ids(view.mineWithoutFeatured), ['other']);
      expect(_ids(view.sharedWithoutFeatured), ['shared']);
      // The full lists still have it (the other tabs show everything).
      expect(_ids(view.mine), ['big', 'other']);
    });

    test('a shared playlist as the big card is left out of the shared list '
        'of the first tab only', () {
      final view = LibraryView([
        _playlist('shared', role: 'EDITOR', updated: '2026-10-25T10:00:00Z'),
      ]);

      expect(view.featured?.id, 'shared');
      expect(view.sharedWithoutFeatured, isEmpty);
      expect(_ids(view.shared), ['shared']);
    });

    test('with no big card nothing is left out', () {
      final view = LibraryView([_playlist('read-only', role: 'VIEWER')]);

      expect(_ids(view.sharedWithoutFeatured), ['read-only']);
      expect(view.mineWithoutFeatured, isEmpty);
    });
  });
}
