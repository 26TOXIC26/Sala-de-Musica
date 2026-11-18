import 'package:app/data/playlist.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_backend.dart';

// A playlist and its songs, as `GET playlists/` gives them (mini phase 5.6). The rows are
// the ones of the real backend (`samplePlaylist` is the seed playlist).

void main() {
  group('Playlist.fromAnswer', () {
    test('reads the seed playlist of the real backend', () {
      final playlist = Playlist.fromAnswer(samplePlaylist())!;

      expect(playlist.id, 'bc1cc07a-3f31-418b-8019-ea0094138a6c');
      expect(playlist.title, 'Late Night Coding Radio');
      expect(
        playlist.description,
        'Real-time collaborative playlist for coding sessions',
      );
      expect(playlist.creatorId, 'f6b3ed2d-f61d-49e6-876f-12e40ce11556');
      expect(playlist.creatorName, 'Bob Dylan');
      expect(playlist.isPublic, isTrue);
      expect(playlist.requiresLicense, isFalse);
      expect(playlist.version, 1);
      expect(playlist.tracksCount, 3);
      expect(playlist.myRole, PlaylistRole.owner);
      expect(playlist.membersCount, 2);
      expect(playlist.tracks.map((track) => track.title), [
        'Resonance',
        'Midnight City',
        'Strobe',
      ]);
      expect(
        playlist.createdAt,
        DateTime.utc(2026, 10, 18, 17, 33, 58, 542, 38),
      );
      expect(playlist.updatedAt?.isUtc, isTrue);
    });

    test('the songs keep the order of the answer', () {
      final playlist = Playlist.fromAnswer(
        samplePlaylist(
          tracks: [
            samplePlaylistTrack(id: 'b', title: 'Second', position: 2000),
            samplePlaylistTrack(id: 'a', title: 'First', position: 1000),
          ],
        ),
      )!;

      expect(playlist.tracks.map((track) => track.id), ['b', 'a']);
    });

    test(
      'a row with no id is not a playlist; neither is a row of the wrong type',
      () {
        expect(Playlist.fromAnswer(null), isNull);
        expect(Playlist.fromAnswer('text'), isNull);
        expect(Playlist.fromAnswer([]), isNull);
        expect(Playlist.fromAnswer({'title': 'No id'}), isNull);
        expect(Playlist.fromAnswer({'id': '   '}), isNull);
        expect(Playlist.fromAnswer({'id': 7}), isNull);
      },
    );

    test('what is missing gets a plain value', () {
      final playlist = Playlist.fromAnswer({'id': 'p1'})!;

      expect(playlist.title, 'Untitled playlist');
      expect(playlist.description, '');
      expect(playlist.creatorId, '');
      expect(playlist.creatorName, 'Someone');
      expect(playlist.isPublic, isTrue);
      expect(playlist.requiresLicense, isFalse);
      expect(playlist.version, 1);
      expect(playlist.tracksCount, 0);
      expect(playlist.myRole, isNull);
      expect(playlist.membersCount, 0);
      expect(playlist.tracks, isEmpty);
      expect(playlist.createdAt, isNull);
      expect(playlist.updatedAt, isNull);
    });

    test('a count that is missing is the number of songs that came', () {
      final playlist = Playlist.fromAnswer({
        'id': 'p1',
        'tracks': [
          samplePlaylistTrack(id: 't1'),
          samplePlaylistTrack(id: 't2'),
        ],
      })!;

      expect(playlist.tracksCount, 2);
    });

    test('the count of the backend wins over the songs that came', () {
      final playlist = Playlist.fromAnswer(
        samplePlaylist(tracksCount: 28, tracks: [samplePlaylistTrack()]),
      )!;

      expect(playlist.tracksCount, 28);
      expect(playlist.tracks, hasLength(1));
    });

    test('blank words are cleaned and empty names are replaced', () {
      final playlist = Playlist.fromAnswer({
        'id': ' p1 ',
        'title': '   ',
        'description': '  A line  ',
        'creator_name': ' ',
      })!;

      expect(playlist.id, 'p1');
      expect(playlist.title, 'Untitled playlist');
      expect(playlist.description, 'A line');
      expect(playlist.creatorName, 'Someone');
    });

    test('only false makes a playlist private, only true makes it need the '
        'license', () {
      expect(
        Playlist.fromAnswer({'id': 'a', 'is_public': false})!.isPublic,
        isFalse,
      );
      expect(
        Playlist.fromAnswer({'id': 'a', 'is_public': 'no'})!.isPublic,
        isTrue,
      );
      expect(
        Playlist.fromAnswer({'id': 'a', 'is_public': null})!.isPublic,
        isTrue,
      );
      expect(
        Playlist.fromAnswer({'id': 'a', 'requires_license': true})!
            .requiresLicense,
        isTrue,
      );
      expect(
        Playlist.fromAnswer({'id': 'a', 'requires_license': 'yes'})!
            .requiresLicense,
        isFalse,
      );
    });

    test('numbers and dates of the wrong type are ignored', () {
      final playlist = Playlist.fromAnswer({
        'id': 'p1',
        'version': 'two',
        'tracks_count': '3',
        'members_count': null,
        'created_at': 5,
        'updated_at': 'not a date',
        'tracks': 'none',
      })!;

      expect(playlist.version, 1);
      expect(playlist.tracksCount, 0);
      expect(playlist.membersCount, 0);
      expect(playlist.createdAt, isNull);
      expect(playlist.updatedAt, isNull);
      expect(playlist.tracks, isEmpty);
    });

    test('a number with a fraction is cut (a version of 2.0 is 2)', () {
      expect(Playlist.fromAnswer({'id': 'p', 'version': 2.0})!.version, 2);
      expect(
        Playlist.fromAnswer({'id': 'p', 'members_count': 5.0})!.membersCount,
        5,
      );
    });

    test('a row of songs that is not a song is left out', () {
      final playlist = Playlist.fromAnswer({
        'id': 'p1',
        'tracks': [
          samplePlaylistTrack(id: 't1'),
          {'title': 'No id'},
          'x',
          null,
        ],
      })!;

      expect(playlist.tracks.map((track) => track.id), ['t1']);
    });
  });

  group('the photo of the creator (mini phase 8.5)', () {
    test('is the address of creator_avatar', () {
      final playlist = Playlist.fromAnswer(
        samplePlaylist(creatorAvatar: 'https://example.com/bob.png'),
      )!;

      expect(playlist.creatorAvatarUrl, 'https://example.com/bob.png');
    });

    test('is null for none, an empty text or a value of the wrong type', () {
      for (final value in [null, '', '  ', 3, false, <String>[]]) {
        final row = {...samplePlaylist(), 'creator_avatar': value};
        expect(
          Playlist.fromAnswer(row)!.creatorAvatarUrl,
          isNull,
          reason: '$value',
        );
      }
    });

    test('stays when the playlist gets new songs, new settings or a new count '
        'of people', () {
      final playlist = Playlist.fromAnswer(
        samplePlaylist(creatorAvatar: 'https://example.com/bob.png'),
      )!;

      expect(
        playlist.withTracks(const [], count: 0).creatorAvatarUrl,
        'https://example.com/bob.png',
      );
      expect(
        playlist.withSettingsOf(playlist).creatorAvatarUrl,
        'https://example.com/bob.png',
      );
      expect(
        playlist.withMembersCount(5).creatorAvatarUrl,
        'https://example.com/bob.png',
      );
    });
  });

  group('a playlist made by hand', () {
    test('has plain values for everything that is not given', () {
      const playlist = Playlist(id: 'p', title: 'T');

      expect(playlist.description, '');
      expect(playlist.creatorId, '');
      expect(playlist.creatorName, 'Someone');
      expect(playlist.isPublic, isTrue);
      expect(playlist.requiresLicense, isFalse);
      expect(playlist.version, 1);
      expect(playlist.tracksCount, 0);
      expect(playlist.myRole, isNull);
      expect(playlist.membersCount, 0);
      expect(playlist.tracks, isEmpty);
      expect(playlist.createdAt, isNull);
      expect(playlist.updatedAt, isNull);
    });

    test('a song made by hand has plain values too', () {
      const track = PlaylistTrack(
        id: 't',
        trackId: 'x',
        title: 'T',
        artist: 'A',
      );

      expect(track.artworkUrl, isNull);
      expect(track.previewUrl, isNull);
      expect(track.durationSec, 0);
      expect(track.position, 0);
      expect(track.addedById, '');
      expect(track.addedByName, isNull);
    });
  });

  group('the role', () {
    test('OWNER, EDITOR and VIEWER; anything else is nobody', () {
      expect(PlaylistRole.fromAnswer('OWNER'), PlaylistRole.owner);
      expect(PlaylistRole.fromAnswer('EDITOR'), PlaylistRole.editor);
      expect(PlaylistRole.fromAnswer('VIEWER'), PlaylistRole.viewer);
      expect(PlaylistRole.fromAnswer(null), isNull);
      expect(PlaylistRole.fromAnswer('owner'), isNull);
      expect(PlaylistRole.fromAnswer('ADMIN'), isNull);
      expect(PlaylistRole.fromAnswer(1), isNull);
    });

    Playlist roleOf(String? role) =>
        Playlist.fromAnswer(samplePlaylist(myRole: role))!;

    test('the owner: mine, in the library, can edit', () {
      final playlist = roleOf('OWNER');
      expect(playlist.isMine, isTrue);
      expect(playlist.isShared, isFalse);
      expect(playlist.inLibrary, isTrue);
      expect(playlist.canEdit, isTrue);
    });

    test('an editor: shared, in the library, can edit', () {
      final playlist = roleOf('EDITOR');
      expect(playlist.isMine, isFalse);
      expect(playlist.isShared, isTrue);
      expect(playlist.inLibrary, isTrue);
      expect(playlist.canEdit, isTrue);
    });

    test('a viewer: shared, in the library, cannot edit', () {
      final playlist = roleOf('VIEWER');
      expect(playlist.isMine, isFalse);
      expect(playlist.isShared, isTrue);
      expect(playlist.inLibrary, isTrue);
      expect(playlist.canEdit, isFalse);
    });

    test('no role (a public playlist that the user only sees): not in the '
        'library at all', () {
      final playlist = roleOf(null);
      expect(playlist.isMine, isFalse);
      expect(playlist.isShared, isFalse);
      expect(playlist.inLibrary, isFalse);
      expect(playlist.canEdit, isFalse);
    });
  });

  group('what a playlist works out', () {
    test('collaborative: more than one person', () {
      expect(
        Playlist.fromAnswer(samplePlaylist(members: 1))!.isCollaborative,
        isFalse,
      );
      expect(
        Playlist.fromAnswer(samplePlaylist(members: 2))!.isCollaborative,
        isTrue,
      );
      expect(Playlist.fromAnswer({'id': 'p'})!.isCollaborative, isFalse);
    });

    test('totalSeconds adds the length of every song', () {
      final playlist = Playlist.fromAnswer(
        samplePlaylist(
          tracks: [
            samplePlaylistTrack(id: 'a', duration: 240),
            samplePlaylistTrack(id: 'b', duration: 243),
            samplePlaylistTrack(id: 'c', duration: 630),
          ],
        ),
      )!;

      expect(playlist.totalSeconds, 1113);
      expect(Playlist.fromAnswer(samplePlaylist(tracks: []))!.totalSeconds, 0);
    });
  });

  group('PlaylistRole.apiName', () {
    test('is the word of the backend, and fromAnswer reads it back', () {
      expect(PlaylistRole.owner.apiName, 'OWNER');
      expect(PlaylistRole.editor.apiName, 'EDITOR');
      expect(PlaylistRole.viewer.apiName, 'VIEWER');
      for (final role in PlaylistRole.values) {
        expect(PlaylistRole.fromAnswer(role.apiName), role);
      }
    });
  });

  group('withMembersCount', () {
    final base = Playlist.fromAnswer(
      samplePlaylist(
        id: 'p1',
        title: 'Mine',
        description: 'About it',
        creator: 'u-1',
        creatorName: 'Maya',
        isPublic: false,
        requiresLicense: true,
        myRole: 'OWNER',
        members: 5,
        version: 7,
        createdAt: '2026-10-01T10:00:00Z',
        updatedAt: '2026-10-02T10:00:00Z',
      ),
    )!;

    test('has the new number and keeps all the rest', () {
      final changed = base.withMembersCount(4);

      expect(changed.membersCount, 4);
      expect(changed.id, 'p1');
      expect(changed.title, 'Mine');
      expect(changed.description, 'About it');
      expect(changed.creatorId, 'u-1');
      expect(changed.creatorName, 'Maya');
      expect(changed.isPublic, isFalse);
      expect(changed.requiresLicense, isTrue);
      expect(changed.version, 7);
      expect(changed.tracksCount, 3);
      expect(changed.tracks, same(base.tracks));
      expect(changed.myRole, PlaylistRole.owner);
      expect(changed.createdAt, DateTime.utc(2026, 10, 1, 10));
      expect(changed.updatedAt, DateTime.utc(2026, 10, 2, 10));
    });

    test('small numbers are kept as they are', () {
      expect(base.withMembersCount(1).membersCount, 1);
      expect(base.withMembersCount(2).membersCount, 2);
      expect(base.withMembersCount(3).membersCount, 3);
    });

    test('a number under 0 is 0, and the old playlist does not change', () {
      expect(base.withMembersCount(-1).membersCount, 0);
      expect(base.withMembersCount(0).membersCount, 0);
      expect(base.membersCount, 5);
    });
  });

  group('withSettingsOf', () {
    final mine = Playlist.fromAnswer(
      samplePlaylist(
        id: 'p1',
        title: 'Old',
        description: 'Old words',
        creator: 'u-1',
        creatorName: 'Maya',
        isPublic: true,
        requiresLicense: false,
        myRole: 'OWNER',
        members: 3,
        version: 7,
        createdAt: '2026-10-01T10:00:00Z',
        updatedAt: '2026-10-02T10:00:00Z',
      ),
    )!;
    final fresh = Playlist.fromAnswer(
      samplePlaylist(
        id: 'p1',
        title: 'New',
        description: 'New words',
        isPublic: false,
        requiresLicense: true,
        version: 99,
        tracks: [],
        members: 1,
        updatedAt: '2026-10-27T12:30:00Z',
      ),
    )!;

    test('takes the settings and the time of the answer', () {
      final changed = mine.withSettingsOf(fresh);

      expect(changed.title, 'New');
      expect(changed.description, 'New words');
      expect(changed.isPublic, isFalse);
      expect(changed.requiresLicense, isTrue);
      expect(changed.updatedAt, DateTime.utc(2026, 10, 27, 12, 30));
    });

    test('keeps the songs, the version, the people and the rest', () {
      final changed = mine.withSettingsOf(fresh);

      expect(changed.id, 'p1');
      expect(changed.tracks, same(mine.tracks));
      expect(changed.tracksCount, 3);
      expect(changed.version, 7);
      expect(changed.membersCount, 3);
      expect(changed.myRole, PlaylistRole.owner);
      expect(changed.creatorId, 'u-1');
      expect(changed.creatorName, 'Maya');
      expect(changed.createdAt, DateTime.utc(2026, 10, 1, 10));
    });

    test('an answer with no time keeps the old time', () {
      final noTime = Playlist.fromAnswer({
        ...samplePlaylist(id: 'p1', title: 'New'),
        'updated_at': null,
      })!;

      expect(
        mine.withSettingsOf(noTime).updatedAt,
        DateTime.utc(2026, 10, 2, 10),
      );
    });

    test('the old playlist does not change', () {
      mine.withSettingsOf(fresh);

      expect(mine.title, 'Old');
      expect(mine.isPublic, isTrue);
    });
  });

  group('PlaylistTrack.withPosition', () {
    test('has the new number and keeps everything else', () {
      final track = PlaylistTrack.fromAnswer(
        samplePlaylistTrack(
          id: 'row-1',
          trackId: '777',
          title: 'Strobe',
          artist: 'deadmau5',
          art: 'https://cdn.example.com/c.jpg',
          preview: 'https://cdn.example.com/p.mp3',
          duration: 600,
          position: 3000.0,
          addedBy: 'u-9',
          addedByName: 'Bob Dylan',
          addedAt: '2026-10-18T17:33:58Z',
        ),
      )!;

      final moved = track.withPosition(1500.5);

      expect(moved.position, 1500.5);
      expect(moved.id, 'row-1');
      expect(moved.trackId, '777');
      expect(moved.title, 'Strobe');
      expect(moved.artist, 'deadmau5');
      expect(moved.artworkUrl, 'https://cdn.example.com/c.jpg');
      expect(moved.previewUrl, 'https://cdn.example.com/p.mp3');
      expect(moved.durationSec, 600);
      expect(moved.addedById, 'u-9');
      expect(moved.addedByName, 'Bob Dylan');
      expect(moved.addedAt, DateTime.utc(2026, 10, 18, 17, 33, 58));
      expect(track.position, 3000.0);
    });
  });

  group('withTracks', () {
    final base = Playlist.fromAnswer(
      samplePlaylist(
        id: 'p1',
        title: 'Mine',
        description: 'About it',
        creator: 'u-1',
        creatorName: 'Maya',
        isPublic: false,
        requiresLicense: true,
        myRole: 'EDITOR',
        members: 3,
        version: 7,
        createdAt: '2026-10-01T10:00:00Z',
        updatedAt: '2026-10-02T10:00:00Z',
      ),
    )!;

    test('has the new songs and the new count, and keeps all the rest', () {
      final track = base.tracks.first;

      final changed = base.withTracks([track], count: 1);

      expect(changed.tracks, [track]);
      expect(changed.tracksCount, 1);
      expect(changed.id, 'p1');
      expect(changed.title, 'Mine');
      expect(changed.description, 'About it');
      expect(changed.creatorId, 'u-1');
      expect(changed.creatorName, 'Maya');
      expect(changed.isPublic, isFalse);
      expect(changed.requiresLicense, isTrue);
      expect(changed.version, 7);
      expect(changed.myRole, PlaylistRole.editor);
      expect(changed.membersCount, 3);
      expect(changed.createdAt, DateTime.utc(2026, 10, 1, 10));
      expect(changed.updatedAt, DateTime.utc(2026, 10, 2, 10));
    });

    test('the old playlist does not change', () {
      base.withTracks(const [], count: 0);

      expect(base.tracks, hasLength(3));
      expect(base.tracksCount, 3);
    });

    test('keeps the version, or takes a new one', () {
      expect(base.withTracks(base.tracks, count: 3).version, 7);
      expect(base.withTracks(base.tracks, count: 3, version: 8).version, 8);
      expect(base.withTracks(base.tracks, count: 3, version: 0).version, 0);
    });

    test('a count under 0 is 0', () {
      expect(base.withTracks(const [], count: -1).tracksCount, 0);
      expect(base.withTracks(const [], count: 0).tracksCount, 0);
    });
  });

  group('PlaylistTrack.fromAnswer', () {
    test('reads a song of the real backend', () {
      final track = PlaylistTrack.fromAnswer(samplePlaylistTrack())!;

      expect(track.id, '44367cf3-231f-426b-b85d-ef740149aec4');
      expect(track.trackId, '101');
      expect(track.title, 'Resonance');
      expect(track.artist, 'HOME');
      expect(track.artworkUrl, isNull);
      expect(track.previewUrl, isNull);
      expect(track.durationSec, 240);
      expect(track.position, 1000.0);
      expect(track.addedById, 'f6b3ed2d-f61d-49e6-876f-12e40ce11556');
      expect(track.addedByName, 'Bob Dylan');
    });

    test('the cover and the preview are kept when they are there', () {
      final track = PlaylistTrack.fromAnswer(
        samplePlaylistTrack(
          art: 'https://img.test/cover.jpg',
          preview: 'https://audio.test/preview.mp3',
        ),
      )!;

      expect(track.artworkUrl, 'https://img.test/cover.jpg');
      expect(track.previewUrl, 'https://audio.test/preview.mp3');
    });

    test('an empty address is no address', () {
      final track = PlaylistTrack.fromAnswer(
        samplePlaylistTrack(art: '  ', preview: ''),
      )!;

      expect(track.artworkUrl, isNull);
      expect(track.previewUrl, isNull);
    });

    test(
      'when the song was added is read, and a missing or wrong time is null',
      () {
        final track = PlaylistTrack.fromAnswer(samplePlaylistTrack())!;

        expect(track.addedAt, DateTime.utc(2026, 10, 18, 17, 33, 58, 555, 22));
        expect(PlaylistTrack.fromAnswer({'id': 't'})!.addedAt, isNull);
        expect(
          PlaylistTrack.fromAnswer({'id': 't', 'added_at': 'later'})!.addedAt,
          isNull,
        );
      },
    );

    test('a position can have a fraction', () {
      final track = PlaylistTrack.fromAnswer(
        samplePlaylistTrack(position: 1500.5),
      )!;

      expect(track.position, 1500.5);
    });

    test('a person who is gone has no name (added_by_name is null)', () {
      final track = PlaylistTrack.fromAnswer(
        samplePlaylistTrack(addedBy: '', addedByName: null),
      )!;

      expect(track.addedById, '');
      expect(track.addedByName, isNull);
      expect(
        PlaylistTrack.fromAnswer(samplePlaylistTrack(addedByName: '  '))!
            .addedByName,
        isNull,
      );
    });

    test('what is missing gets a plain value', () {
      final track = PlaylistTrack.fromAnswer({'id': 't1'})!;

      expect(track.trackId, '');
      expect(track.title, 'Untitled');
      expect(track.artist, 'Unknown artist');
      expect(track.durationSec, 0);
      expect(track.position, 0);
    });

    test('a row with no id is not a song', () {
      expect(PlaylistTrack.fromAnswer(null), isNull);
      expect(PlaylistTrack.fromAnswer('x'), isNull);
      expect(PlaylistTrack.fromAnswer({'title': 'No id'}), isNull);
      expect(PlaylistTrack.fromAnswer({'id': ''}), isNull);
    });

    test('numbers of the wrong type are 0', () {
      final track = PlaylistTrack.fromAnswer({
        'id': 't1',
        'duration_sec': '240',
        'position': 'first',
      })!;

      expect(track.durationSec, 0);
      expect(track.position, 0);
    });
  });

  group('the Premium mark of the creator (bonus VI.3)', () {
    test('creator_is_premium is read, and the default is Free', () {
      expect(
        Playlist.fromAnswer(samplePlaylist(creatorPremium: true))!
            .creatorPremium,
        isTrue,
      );
      expect(Playlist.fromAnswer(samplePlaylist())!.creatorPremium, isFalse);
      expect(Playlist.fromAnswer({'id': 'p1'})!.creatorPremium, isFalse);
    });

    test('the copies of a playlist keep it', () {
      final playlist = Playlist.fromAnswer(
        samplePlaylist(creatorPremium: true),
      )!;

      expect(playlist.withTracks(const [], count: 0).creatorPremium, isTrue);
      expect(playlist.withMembersCount(3).creatorPremium, isTrue);
      expect(playlist.withSettingsOf(playlist).creatorPremium, isTrue);
    });
  });
}
