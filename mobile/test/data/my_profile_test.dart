import 'package:app/data/my_profile.dart';
import 'package:flutter_test/flutter_test.dart';

// The answer of the real backend to `GET users/me/` for alice (read on
// 2026-10-23): a text that was never written is `null`.
const _alice = {
  'id': '68b53d36-6477-48ac-b1c1-5bd535e9d10d',
  'email': 'alice@42.fr',
  'display_name': 'Alice Wonder',
  'avatar_url': null,
  'public_bio': 'Electronic & Synthwave lover from Paris',
  'friends_only_bio': 'Call me on Signal: +33612345678',
  'private_notes': 'Secret VIP Spotify playlist playlist_xyz',
  'music_preferences': ['Electronic', 'Synthwave', 'French Touch'],
  'date_joined': '2026-10-18T17:33:58.397506Z',
};

void main() {
  group('MyProfile.fromAnswer', () {
    test('reads the answer of the real backend', () {
      final profile = MyProfile.fromAnswer(_alice)!;

      expect(profile.id, '68b53d36-6477-48ac-b1c1-5bd535e9d10d');
      expect(profile.email, 'alice@42.fr');
      expect(profile.displayName, 'Alice Wonder');
      expect(profile.avatarUrl, isNull);
      expect(profile.publicBio, 'Electronic & Synthwave lover from Paris');
      expect(profile.friendsOnlyBio, 'Call me on Signal: +33612345678');
      expect(profile.privateNotes, 'Secret VIP Spotify playlist playlist_xyz');
      expect(profile.musicPreferences, [
        'Electronic',
        'Synthwave',
        'French Touch',
      ]);
    });

    test('a text that was never written (null) is an empty text', () {
      final profile = MyProfile.fromAnswer({
        ..._alice,
        'public_bio': null,
        'friends_only_bio': null,
        'private_notes': null,
      })!;

      expect(profile.publicBio, '');
      expect(profile.friendsOnlyBio, '');
      expect(profile.privateNotes, '');
    });

    test('an address of a picture is kept, and an empty one is no address', () {
      expect(
        MyProfile.fromAnswer({
          ..._alice,
          'avatar_url': 'https://example.com/me.png',
        })!.avatarUrl,
        'https://example.com/me.png',
      );
      expect(
        MyProfile.fromAnswer({..._alice, 'avatar_url': ''})!.avatarUrl,
        isNull,
      );
      expect(
        MyProfile.fromAnswer({..._alice, 'avatar_url': '   '})!.avatarUrl,
        isNull,
      );
    });

    test('the genres: only real names are kept, without spaces around', () {
      final profile = MyProfile.fromAnswer({
        ..._alice,
        'music_preferences': [
          ' Jazz ',
          '',
          '   ',
          42,
          null,
          'Rock',
          ['x'],
        ],
      })!;

      expect(profile.musicPreferences, ['Jazz', 'Rock']);
    });

    test('genres that are not a list give no genre', () {
      for (final value in [
        null,
        'Jazz',
        42,
        {'a': 1},
      ]) {
        expect(
          MyProfile.fromAnswer({..._alice, 'music_preferences': value})!
              .musicPreferences,
          isEmpty,
          reason: '$value',
        );
      }
    });

    test('a value of the wrong type is ignored (an empty text), no crash', () {
      final profile = MyProfile.fromAnswer({
        ..._alice,
        'display_name': 42,
        'public_bio': ['not', 'a', 'text'],
        'avatar_url': 7,
      })!;

      expect(profile.displayName, '');
      expect(profile.publicBio, '');
      expect(profile.avatarUrl, isNull);
    });

    test('an answer that is not a profile gives null', () {
      expect(MyProfile.fromAnswer(null), isNull);
      expect(MyProfile.fromAnswer('profile'), isNull);
      expect(MyProfile.fromAnswer([_alice]), isNull);
      expect(MyProfile.fromAnswer(<String, Object?>{}), isNull);
      expect(MyProfile.fromAnswer({..._alice, 'id': null}), isNull);
      expect(MyProfile.fromAnswer({..._alice, 'id': ''}), isNull);
      expect(MyProfile.fromAnswer({..._alice, 'email': null}), isNull);
      expect(MyProfile.fromAnswer({..._alice, 'email': ''}), isNull);
    });
  });

  group('MyProfile', () {
    test('two profiles with the same values are equal', () {
      expect(MyProfile.fromAnswer(_alice), MyProfile.fromAnswer(_alice));
      expect(
        MyProfile.fromAnswer(_alice).hashCode,
        MyProfile.fromAnswer(_alice).hashCode,
      );
    });

    test('a difference in any field makes them different', () {
      final base = MyProfile.fromAnswer(_alice);
      for (final change in <String, Object?>{
        'id': 'other',
        'email': 'other@42.fr',
        'display_name': 'Other',
        'avatar_url': 'https://example.com/a.png',
        'public_bio': 'Other',
        'friends_only_bio': 'Other',
        'private_notes': 'Other',
        'music_preferences': ['Other'],
      }.entries) {
        expect(
          MyProfile.fromAnswer({..._alice, change.key: change.value}),
          isNot(base),
          reason: change.key,
        );
      }
    });

    test('the genres are compared by value, in order', () {
      final one = MyProfile.fromAnswer({
        ..._alice,
        'music_preferences': ['A', 'B'],
      });
      final same = MyProfile.fromAnswer({
        ..._alice,
        'music_preferences': ['A', 'B'],
      });
      final swapped = MyProfile.fromAnswer({
        ..._alice,
        'music_preferences': ['B', 'A'],
      });
      expect(one, same);
      expect(one, isNot(swapped));
    });

    test('the private texts are not written by toString (a log)', () {
      final text = MyProfile.fromAnswer(_alice).toString();

      expect(text, isNot(contains('Secret')));
      expect(text, isNot(contains('Signal')));
      expect(text, isNot(contains('alice@42.fr')));
    });
  });
}
