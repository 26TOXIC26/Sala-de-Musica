import 'package:app/data/playlist.dart';
import 'package:app/data/playlist_member.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_backend.dart';

// A person of a playlist, as `GET playlists/{id}/members/` gives it (mini phase 5.9).

void main() {
  group('PlaylistMember.fromAnswer', () {
    test('reads the owner of the seed playlist of the real backend', () {
      final member = PlaylistMember.fromAnswer(samplePlaylistMember())!;

      expect(member.id, 'd2bb89c0-104b-465b-acf0-7ab27b908db3');
      expect(member.userId, 'f6b3ed2d-f61d-49e6-876f-12e40ce11556');
      expect(member.name, 'Bob Dylan');
      expect(member.avatarUrl, isNull);
      expect(member.role, PlaylistRole.owner);
    });

    test('an editor and a viewer', () {
      expect(
        PlaylistMember.fromAnswer(samplePlaylistMember(role: 'EDITOR'))!.role,
        PlaylistRole.editor,
      );
      expect(
        PlaylistMember.fromAnswer(samplePlaylistMember(role: 'VIEWER'))!.role,
        PlaylistRole.viewer,
      );
    });

    test('the picture is kept when it is there, and an empty address is no picture', () {
      expect(
        PlaylistMember.fromAnswer(
          samplePlaylistMember(avatar: 'https://img.test/me.jpg'),
        )!.avatarUrl,
        'https://img.test/me.jpg',
      );
      expect(
        PlaylistMember.fromAnswer(samplePlaylistMember(avatar: '  '))!
            .avatarUrl,
        isNull,
      );
    });

    test('a row with no id, or with a role that the app does not know, is no member', () {
      expect(PlaylistMember.fromAnswer(null), isNull);
      expect(PlaylistMember.fromAnswer('x'), isNull);
      expect(PlaylistMember.fromAnswer(samplePlaylistMember(id: '')), isNull);
      expect(
        PlaylistMember.fromAnswer(samplePlaylistMember(role: 'ADMIN')),
        isNull,
      );
      expect(
        PlaylistMember.fromAnswer(samplePlaylistMember(role: 'owner')),
        isNull,
      );
      expect(PlaylistMember.fromAnswer({'id': 'a'}), isNull);
    });

    test('a name that is not written is Someone; the spaces are cleaned', () {
      expect(
        PlaylistMember.fromAnswer(samplePlaylistMember(userName: ''))!.name,
        'Someone',
      );
      expect(
        PlaylistMember.fromAnswer(samplePlaylistMember(userName: '  Maya  '))!
            .name,
        'Maya',
      );
    });
  });

  group('the face of a person (the first letter)', () {
    String initialOf(String name) =>
        PlaylistMember.fromAnswer(samplePlaylistMember(userName: name))!
            .initial;

    test('is the first letter of the name, in capital', () {
      expect(initialOf('Maya Lin'), 'M');
      expect(initialOf('sara'), 'S');
      expect(initialOf('  julian'), 'J');
    });

    test('works for other alphabets and for an emoji (one character, not two halves)', () {
      expect(initialOf('سلمى'), 'س');
      expect(initialOf('李雷'), '李');
      expect(initialOf('😀 smile'), '😀');
    });

    test('a name that is not written gives the face of Someone', () {
      expect(initialOf(''), 'S');
    });

    test('a member made by hand with a blank name has a ?', () {
      const member = PlaylistMember(
        id: 'a',
        userId: 'u',
        name: '   ',
        role: PlaylistRole.viewer,
      );

      expect(member.initial, '?');
    });
  });

  group('withRole', () {
    test('has the new role and keeps the person', () {
      final member = PlaylistMember.fromAnswer(
        samplePlaylistMember(
          id: 'row-1',
          user: 'u-7',
          userName: 'Sara Chen',
          avatar: 'https://example.com/sara.jpg',
          role: 'EDITOR',
        ),
      )!;

      final changed = member.withRole(PlaylistRole.viewer);

      expect(changed.role, PlaylistRole.viewer);
      expect(changed.id, 'row-1');
      expect(changed.userId, 'u-7');
      expect(changed.name, 'Sara Chen');
      expect(changed.avatarUrl, 'https://example.com/sara.jpg');
      expect(member.role, PlaylistRole.editor);
    });
  });

  group('the Premium mark (bonus VI.3)', () {
    test('user_is_premium makes a Premium member, and the default is Free', () {
      expect(
        PlaylistMember.fromAnswer(samplePlaylistMember(premium: true))!.premium,
        isTrue,
      );
      expect(
        PlaylistMember.fromAnswer(samplePlaylistMember())!.premium,
        isFalse,
      );
      final older = Map<String, Object?>.of(samplePlaylistMember())
        ..remove('user_is_premium');
      expect(PlaylistMember.fromAnswer(older)!.premium, isFalse);
    });

    test('a change of the role keeps the mark', () {
      final member = PlaylistMember.fromAnswer(
        samplePlaylistMember(premium: true, role: 'VIEWER'),
      )!;

      expect(member.withRole(PlaylistRole.editor).premium, isTrue);
    });
  });
}
