import 'package:app/data/person.dart';
import 'package:app/data/user_profile.dart';
import 'package:flutter_test/flutter_test.dart';

// The profile of another user (mini phase 2.15): what `GET users/search/` and
// `GET users/{id}/` answer.

void main() {
  Map<String, Object?> row({Map<String, Object?> more = const {}}) => {
    'id': 'u-bob',
    'display_name': 'Bob Dylan',
    'avatar_url': 'https://example.com/bob.png',
    'public_bio': 'Rock, Indie and Jazz enthusiast',
    'music_preferences': ['Rock', 'Jazz', 'Blues'],
    ...more,
  };

  test('a stranger: the name, the picture, the public bio and the genres, '
      'and no friends-only text', () {
    final profile = UserProfile.fromAnswer(row())!;

    expect(
      profile.person,
      const Person(
        id: 'u-bob',
        name: 'Bob Dylan',
        avatarUrl: 'https://example.com/bob.png',
      ),
    );
    expect(profile.publicBio, 'Rock, Indie and Jazz enthusiast');
    expect(profile.genres, ['Rock', 'Jazz', 'Blues']);
    expect(profile.friendsOnlyBio, isNull);
  });

  test('a friend: the friends-only text comes too', () {
    final profile = UserProfile.fromAnswer(
      row(more: {'friends_only_bio': 'Come on Sundays.'}),
    )!;

    expect(profile.friendsOnlyBio, 'Come on Sundays.');
  });

  test('a friend who wrote nothing: an empty text (not null), so the page '
      'knows that it is a friend', () {
    for (final empty in ['', null, 5]) {
      final profile = UserProfile.fromAnswer(
        row(more: {'friends_only_bio': empty}),
      )!;
      expect(profile.friendsOnlyBio, '', reason: '$empty');
    }
  });

  test('the texts lose the spaces around them', () {
    final profile = UserProfile.fromAnswer(
      row(
        more: {
          'display_name': '  Bob  ',
          'public_bio': ' hi ',
          'friends_only_bio': ' yo ',
          'avatar_url': ' https://example.com/b.png ',
          'music_preferences': [' Rock '],
        },
      ),
    )!;

    expect(profile.person.name, 'Bob');
    expect(profile.publicBio, 'hi');
    expect(profile.friendsOnlyBio, 'yo');
    expect(profile.person.avatarUrl, 'https://example.com/b.png');
    expect(profile.genres, ['Rock']);
  });

  test('no name is "Someone", no picture is null, no bio is empty', () {
    final profile = UserProfile.fromAnswer({'id': 'u-x'})!;

    expect(profile.person.name, 'Someone');
    expect(profile.person.avatarUrl, isNull);
    expect(profile.publicBio, '');
    expect(profile.genres, isEmpty);
    expect(profile.friendsOnlyBio, isNull);
  });

  test('blank name and blank picture count as nothing', () {
    final profile = UserProfile.fromAnswer(
      row(more: {'display_name': '   ', 'avatar_url': '  '}),
    )!;

    expect(profile.person.name, 'Someone');
    expect(profile.person.avatarUrl, isNull);
  });

  test('values of the wrong type are ignored, and genres that are not texts '
      'or are blank are left out', () {
    final profile = UserProfile.fromAnswer(
      row(
        more: {
          'display_name': 5,
          'avatar_url': 5,
          'public_bio': ['x'],
          'music_preferences': ['Rock', 3, null, '  ', 'Jazz'],
        },
      ),
    )!;

    expect(profile.person.name, 'Someone');
    expect(profile.person.avatarUrl, isNull);
    expect(profile.publicBio, '');
    expect(profile.genres, ['Rock', 'Jazz']);
    expect(
      UserProfile.fromAnswer(row(more: {'music_preferences': 'Rock'}))!.genres,
      isEmpty,
    );
    expect(
      UserProfile.fromAnswer(row(more: {'music_preferences': null}))!.genres,
      isEmpty,
    );
  });

  test('a number as id is read as text; no id (or an empty one) is not a '
      'profile', () {
    expect(UserProfile.fromAnswer({'id': 7})!.person.id, '7');
    expect(UserProfile.fromAnswer({'display_name': 'x'}), isNull);
    expect(UserProfile.fromAnswer({'id': ''}), isNull);
    expect(UserProfile.fromAnswer({'id': null}), isNull);
    expect(UserProfile.fromAnswer({'id': true}), isNull);
  });

  test('something that is not a map is not a profile', () {
    expect(UserProfile.fromAnswer(null), isNull);
    expect(UserProfile.fromAnswer('hello'), isNull);
    expect(UserProfile.fromAnswer([1]), isNull);
  });

  test('two profiles with the same content are equal', () {
    expect(UserProfile.fromAnswer(row()), UserProfile.fromAnswer(row()));
    expect(
      UserProfile.fromAnswer(row()).hashCode,
      UserProfile.fromAnswer(row()).hashCode,
    );
    expect(
      UserProfile.fromAnswer(row()),
      isNot(UserProfile.fromAnswer(row(more: {'public_bio': 'other'}))),
    );
    expect(
      UserProfile.fromAnswer(row()),
      isNot(
        UserProfile.fromAnswer(
          row(
            more: {
              'music_preferences': ['Rock'],
            },
          ),
        ),
      ),
    );
    expect(
      UserProfile.fromAnswer(row()),
      isNot(UserProfile.fromAnswer(row(more: {'friends_only_bio': ''}))),
    );
    expect(
      UserProfile.fromAnswer(row()),
      isNot(UserProfile.fromAnswer(row(more: {'id': 'u-other'}))),
    );
  });

  group('the Premium mark (bonus VI.3)', () {
    test('is_premium true: the account is Premium', () {
      final profile = UserProfile.fromAnswer(row(more: {'is_premium': true}))!;

      expect(profile.premium, isTrue);
    });

    test('is_premium false: the account is Free', () {
      final profile = UserProfile.fromAnswer(row(more: {'is_premium': false}))!;

      expect(profile.premium, isFalse);
    });

    test(
      'an older backend says nothing, and a value that is not a yes is no',
      () {
        expect(UserProfile.fromAnswer(row())!.premium, isFalse);
        for (final odd in [null, 'true', 1, 'PREMIUM', const <Object?>[]]) {
          expect(
            UserProfile.fromAnswer(row(more: {'is_premium': odd}))!.premium,
            isFalse,
            reason: '$odd',
          );
        }
      },
    );

    test('a friend who is Premium has the text for friends and the mark', () {
      final profile = UserProfile.fromAnswer(
        row(more: {'friends_only_bio': 'Come on Sundays.', 'is_premium': true}),
      )!;

      expect(profile.friendsOnlyBio, 'Come on Sundays.');
      expect(profile.premium, isTrue);
    });

    test('is part of what makes two profiles equal', () {
      expect(
        UserProfile.fromAnswer(row(more: {'is_premium': true})),
        UserProfile.fromAnswer(row(more: {'is_premium': true})),
      );
      expect(
        UserProfile.fromAnswer(row(more: {'is_premium': true})),
        isNot(UserProfile.fromAnswer(row(more: {'is_premium': false}))),
      );
      expect(
        UserProfile.fromAnswer(row(more: {'is_premium': true}))!.hashCode,
        isNot(
          UserProfile.fromAnswer(row(more: {'is_premium': false}))!.hashCode,
        ),
      );
    });
  });

  test('toString names the person', () {
    expect(UserProfile.fromAnswer(row()).toString(), 'UserProfile(Bob Dylan)');
  });
}
