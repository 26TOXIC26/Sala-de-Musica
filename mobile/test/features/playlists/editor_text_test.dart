import 'package:app/data/playlist.dart';
import 'package:app/features/playlists/editor_text.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_backend.dart';

// The words of the editor (mini phase 5.9): the button of the members, who added a song, and
// the length of a song.

final _now = DateTime.utc(2026, 10, 27, 12);

PlaylistTrack _track({
  String? addedAt,
  String addedBy = 'u-sara',
  String? name = 'Sara',
  int duration = 258,
}) {
  final row = samplePlaylistTrack(
    addedBy: addedBy,
    addedByName: name,
    duration: duration,
  );
  if (addedAt == null) {
    row.remove('added_at');
  } else {
    row['added_at'] = addedAt;
  }
  return PlaylistTrack.fromAnswer(row)!;
}

void main() {
  group('membersButtonText', () {
    test('1 Member, 2 Members, 5 Members, 0 Members', () {
      expect(membersButtonText(1), '1 Member');
      expect(membersButtonText(2), '2 Members');
      expect(membersButtonText(5), '5 Members');
      expect(membersButtonText(0), '0 Members');
    });
  });

  group('isRecentlyAdded', () {
    test('a song added less than an hour ago is recent', () {
      expect(
        isRecentlyAdded(_track(addedAt: '2026-10-27T11:58:00Z'), _now),
        isTrue,
      );
      expect(
        isRecentlyAdded(_track(addedAt: '2026-10-27T11:00:01Z'), _now),
        isTrue,
      );
      expect(
        isRecentlyAdded(_track(addedAt: '2026-10-27T12:00:00Z'), _now),
        isTrue,
      );
    });

    test('an hour ago or more is not recent', () {
      expect(
        isRecentlyAdded(_track(addedAt: '2026-10-27T11:00:00Z'), _now),
        isFalse,
      );
      expect(
        isRecentlyAdded(_track(addedAt: '2026-10-26T12:00:00Z'), _now),
        isFalse,
      );
    });

    test(
      'a time a little in the future (a clock that runs fast) is recent',
      () {
        expect(
          isRecentlyAdded(_track(addedAt: '2026-10-27T12:00:30Z'), _now),
          isTrue,
        );
      },
    );

    test('a song with no time is not recent', () {
      expect(isRecentlyAdded(_track(), _now), isFalse);
    });
  });

  group('addedByParts (mini phase 8.6)', () {
    test('a recent song: the name and the time, with its space', () {
      expect(addedByParts(_track(addedAt: '2026-10-27T11:58:00Z'), now: _now), (
        name: 'Sara',
        after: ' 2m ago',
      ));
      expect(addedByParts(_track(addedAt: '2026-10-27T11:59:40Z'), now: _now), (
        name: 'Sara',
        after: ' just now',
      ));
    });

    test('an older song, and a song with no time: the name and nothing after '
        'it', () {
      expect(addedByParts(_track(addedAt: '2026-10-26T09:00:00Z'), now: _now), (
        name: 'Sara',
        after: '',
      ));
      expect(addedByParts(_track(), now: _now), (name: 'Sara', after: ''));
    });

    test('the song of the user has the name You', () {
      expect(
        addedByParts(
          _track(
            addedBy: 'u-me',
            name: 'Maya',
            addedAt: '2026-10-27T11:58:00Z',
          ),
          now: _now,
          myId: 'u-me',
        ),
        (name: 'You', after: ' 2m ago'),
      );
    });

    test('nobody is known: null', () {
      expect(addedByParts(_track(name: null), now: _now), isNull);
    });

    test('Added by and the two parts are the line of addedByText', () {
      for (final added in [
        null,
        '2026-10-27T11:58:00Z',
        '2026-10-26T09:00:00Z',
      ]) {
        final track = _track(addedAt: added);
        final parts = addedByParts(track, now: _now)!;
        expect(
          addedByText(track, now: _now),
          'Added by ${parts.name}${parts.after}',
        );
      }
    });
  });

  group('addedByText', () {
    test('a recent song has the time: Added by Sara 2m ago', () {
      expect(
        addedByText(_track(addedAt: '2026-10-27T11:58:00Z'), now: _now),
        'Added by Sara 2m ago',
      );
    });

    test('a song of a few seconds ago says just now, in small letters', () {
      expect(
        addedByText(_track(addedAt: '2026-10-27T11:59:40Z'), now: _now),
        'Added by Sara just now',
      );
    });

    test('an older song has no time: Added by Devon', () {
      expect(
        addedByText(
          _track(addedAt: '2026-10-26T09:00:00Z', name: 'Devon'),
          now: _now,
        ),
        'Added by Devon',
      );
    });

    test('a song with no time is Added by Sara, nothing more', () {
      expect(addedByText(_track(), now: _now), 'Added by Sara');
    });

    test('the song of the user is Added by You (also when it is recent)', () {
      expect(
        addedByText(
          _track(
            addedBy: 'u-me',
            name: 'Maya',
            addedAt: '2026-10-26T09:00:00Z',
          ),
          now: _now,
          myId: 'u-me',
        ),
        'Added by You',
      );
      expect(
        addedByText(
          _track(
            addedBy: 'u-me',
            name: 'Maya',
            addedAt: '2026-10-27T11:58:00Z',
          ),
          now: _now,
          myId: 'u-me',
        ),
        'Added by You 2m ago',
      );
    });

    test(
      'another person is not You, and an unknown id of the user is nobody',
      () {
        expect(
          addedByText(_track(), now: _now, myId: 'u-other'),
          'Added by Sara',
        );
        expect(
          addedByText(
            _track(addedBy: ''),
            now: _now,
            myId: '',
          ),
          'Added by Sara',
        );
        expect(
          addedByText(_track(addedBy: ''), now: _now, myId: null),
          'Added by Sara',
        );
      },
    );

    test('an account that is gone has no line', () {
      expect(addedByText(_track(addedBy: '', name: null), now: _now), isNull);
      expect(
        addedByText(
          _track(addedBy: '', name: null),
          now: _now,
          myId: 'u-me',
        ),
        isNull,
      );
    });
  });

  group('trackLengthText', () {
    test('minutes and seconds: 4:18', () {
      expect(trackLengthText(_track(duration: 258)), '4:18');
      expect(trackLengthText(_track(duration: 30)), '0:30');
      expect(trackLengthText(_track(duration: 3)), '0:03');
    });

    test('a length that is not known gives no text', () {
      expect(trackLengthText(_track(duration: 0)), isNull);
    });
  });
}
