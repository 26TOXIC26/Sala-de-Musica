import 'package:app/app/router/app_routes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('the page of another user (2.16)', () {
    test('the address of a user is /profile/<id>', () {
      expect(
        AppRoutes.otherProfileOf('f6b3ed2d-f61d-49e6-876f-12e40ce11556'),
        '/profile/f6b3ed2d-f61d-49e6-876f-12e40ce11556',
      );
    });

    test('a space, a slash or a question mark in an id is written safely, so '
        'it stays one part of the address', () {
      expect(AppRoutes.otherProfileOf('a b/c?d'), '/profile/a%20b%2Fc%3Fd');
      expect(Uri.parse(AppRoutes.otherProfileOf('a b/c?d')).pathSegments, [
        'profile',
        'a b/c?d',
      ]);
    });

    test('the pattern of the route has the name of the part: userId', () {
      expect(AppRoutes.otherProfile, '/profile/:userId');
    });

    test('Now Playing has its own address, /player', () {
      expect(AppRoutes.player, '/player');
    });

    test('the fixed addresses of /profile are not the pattern', () {
      expect(AppRoutes.editProfile, '/profile/edit');
      expect(AppRoutes.friends, '/profile/friends');
    });
  });

  group('Create Room (4.7)', () {
    test('has its own address, /events/create, under the Events tab', () {
      expect(AppRoutes.createRoom, '/events/create');
      expect(AppRoutes.createRoom, startsWith('${AppRoutes.events}/'));
    });
  });

  group('Create Room, step 2 (4.10)', () {
    test('the review is under the form: /events/create/review', () {
      expect(AppRoutes.createRoomReview, '/events/create/review');
      expect(
        AppRoutes.createRoomReview,
        startsWith('${AppRoutes.createRoom}/'),
      );
    });
  });

  group('the live room (4.13)', () {
    test(
      'has the address /events/:eventId, and a function writes the real one',
      () {
        expect(AppRoutes.eventRoom, '/events/:eventId');
        expect(AppRoutes.eventRoomFor('abc-123'), '/events/abc-123');
      },
    );

    test(
      'the fixed addresses of Create Room are not the pattern of a room',
      () {
        expect(AppRoutes.eventRoomFor('create'), AppRoutes.createRoom);
        expect(AppRoutes.createRoom, isNot(AppRoutes.eventRoomFor('abc')));
      },
    );
  });

  group('the editor of a playlist (5.8)', () {
    test('the address is /playlists/<id>, under the Playlists tab', () {
      expect(
        AppRoutes.playlistEditorFor('bc1cc07a-3f31-418b-8019-ea0094138a6c'),
        '/playlists/bc1cc07a-3f31-418b-8019-ea0094138a6c',
      );
      expect(
        AppRoutes.playlistEditorFor('x'),
        startsWith('${AppRoutes.playlists}/'),
      );
    });

    test('a space, a slash or a question mark in an id is written safely', () {
      expect(
        AppRoutes.playlistEditorFor('a b/c?d'),
        '/playlists/a%20b%2Fc%3Fd',
      );
      expect(Uri.parse(AppRoutes.playlistEditorFor('a b/c?d')).pathSegments, [
        'playlists',
        'a b/c?d',
      ]);
    });

    test('the pattern of the route has the name of the part: playlistId', () {
      expect(AppRoutes.playlistEditor, '/playlists/:playlistId');
    });

    test('the Members page is /playlists/<id>/members', () {
      expect(AppRoutes.playlistMembers, '/playlists/:playlistId/members');
      expect(
        AppRoutes.playlistMembersFor('bc1cc07a-3f31-418b-8019-ea0094138a6c'),
        '/playlists/bc1cc07a-3f31-418b-8019-ea0094138a6c/members',
      );
    });

    test('an id in the address of the Members page is written safely', () {
      expect(
        AppRoutes.playlistMembersFor('a b/c?d'),
        '/playlists/a%20b%2Fc%3Fd/members',
      );
      expect(Uri.parse(AppRoutes.playlistMembersFor('a b/c?d')).pathSegments, [
        'playlists',
        'a b/c?d',
        'members',
      ]);
    });
  });
}
