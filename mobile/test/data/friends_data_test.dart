import 'package:app/data/friends_data.dart';
import 'package:app/data/friendship.dart';
import 'package:app/data/person.dart';
import 'package:flutter_test/flutter_test.dart';

Friendship _row(
  String id,
  String name,
  FriendshipStatus status, {
  bool iAmSender = true,
  DateTime? createdAt,
}) {
  return Friendship(
    id: id,
    person: Person(id: 'u-$id', name: name),
    status: status,
    iAmSender: iAmSender,
    createdAt: createdAt,
  );
}

void main() {
  final day1 = DateTime.utc(2026, 10, 1);
  final day2 = DateTime.utc(2026, 10, 2);
  final day3 = DateTime.utc(2026, 10, 3);

  final data = FriendsData([
    _row('1', 'zed', FriendshipStatus.accepted),
    _row('2', 'Adam', FriendshipStatus.accepted, iAmSender: false),
    _row(
      '3',
      'Cara',
      FriendshipStatus.pending,
      iAmSender: false,
      createdAt: day1,
    ),
    _row(
      '4',
      'Dina',
      FriendshipStatus.pending,
      iAmSender: false,
      createdAt: day3,
    ),
    _row('5', 'Eve', FriendshipStatus.pending, iAmSender: false),
    _row('6', 'Finn', FriendshipStatus.pending, createdAt: day2),
    _row('7', 'Gus', FriendshipStatus.pending, createdAt: day3),
    _row('8', 'Hal', FriendshipStatus.rejected),
    _row('9', 'Ivy', FriendshipStatus.rejected, iAmSender: false),
    _row('10', 'Jo', FriendshipStatus.unknown),
  ]);

  test('the friends are the accepted ones, by name, the case ignored', () {
    expect(data.friends.map((person) => person.name), ['Adam', 'zed']);
  });

  test('the requests that wait for the user: pending, sent by the others, '
      'the newest first, the ones with no date last', () {
    expect(data.received.map((row) => row.person.name), [
      'Dina',
      'Cara',
      'Eve',
    ]);
  });

  test('the requests that the user sent: pending, sent by the user, the '
      'newest first', () {
    expect(data.sent.map((row) => row.person.name), ['Gus', 'Finn']);
  });

  test('refused and unknown rows are in none of the 3 lists', () {
    final all = [
      ...data.friends.map((person) => person.name),
      ...data.received.map((row) => row.person.name),
      ...data.sent.map((row) => row.person.name),
    ];
    expect(all, isNot(contains('Hal')));
    expect(all, isNot(contains('Ivy')));
    expect(all, isNot(contains('Jo')));
  });

  test('no rows: 3 empty lists', () {
    const empty = FriendsData([]);
    expect(empty.friends, isEmpty);
    expect(empty.received, isEmpty);
    expect(empty.sent, isEmpty);
  });

  test('a row with no date comes after a row with a date, whatever the order '
      'of the backend', () {
    final dated = _row(
      'd',
      'D',
      FriendshipStatus.pending,
      iAmSender: false,
      createdAt: day1,
    );
    final undated = _row('u', 'U', FriendshipStatus.pending, iAmSender: false);

    expect(FriendsData([undated, dated]).received.map((r) => r.id), ['d', 'u']);
    expect(FriendsData([dated, undated]).received.map((r) => r.id), ['d', 'u']);
    expect(FriendsData([undated, dated, undated]).received.map((r) => r.id), [
      'd',
      'u',
      'u',
    ]);
  });

  test('two rows with no date keep their order', () {
    final two = FriendsData([
      _row('a', 'A', FriendshipStatus.pending, iAmSender: false),
      _row('b', 'B', FriendshipStatus.pending, iAmSender: false),
    ]);
    expect(two.received.map((row) => row.id), ['a', 'b']);
  });

  test(
    'a request that is accepted becomes a friend, and leaves the requests',
    () {
      final next = data.withStatus('3', FriendshipStatus.accepted);

      expect(next.friends.map((person) => person.name), [
        'Adam',
        'Cara',
        'zed',
      ]);
      expect(next.received.map((row) => row.person.name), ['Dina', 'Eve']);
    },
  );

  test('a request that is refused leaves the requests and is not a friend', () {
    final next = data.withStatus('4', FriendshipStatus.rejected);

    expect(next.received.map((row) => row.person.name), ['Cara', 'Eve']);
    expect(next.friends.map((person) => person.name), ['Adam', 'zed']);
  });

  test('another id changes nothing, and the old data is not changed', () {
    final next = data.withStatus('nope', FriendshipStatus.accepted);

    expect(next.friends, hasLength(2));
    expect(data.withStatus('3', FriendshipStatus.accepted), isNot(same(data)));
    expect(data.received, hasLength(3));
  });

  group('how the user stands with a person', () {
    // The ids of the rows are 'u-<id>' (see _row).
    test('an accepted row: friends, whoever sent it', () {
      expect(data.relationTo('u-1'), Relation.friends);
      expect(data.relationTo('u-2'), Relation.friends);
    });

    test('a request that the user sent and nobody answered: requested', () {
      expect(data.relationTo('u-6'), Relation.requested);
    });

    test('a request that the person refused: declined (not "requested" for '
        'ever)', () {
      expect(data.relationTo('u-8'), Relation.declined);
    });

    test('a request of the person that waits: asked', () {
      expect(data.relationTo('u-3'), Relation.asked);
    });

    test('a request of the person that the user refused: nothing (the user '
        'can ask them)', () {
      expect(data.relationTo('u-9'), Relation.none);
    });

    test('a row of an unknown status that the user sent still exists, so the '
        'user cannot ask again; a person with no row: nothing', () {
      expect(data.relationTo('u-10'), Relation.requested);
      expect(data.relationTo('u-nobody'), Relation.none);
      expect(const FriendsData([]).relationTo('u-1'), Relation.none);
    });

    test('two rows with the same person: friends wins over everything, then '
        'requested over asked, in any order', () {
      final sent = _row('s', 'X', FriendshipStatus.pending);
      final asked = Friendship(
        id: 'a',
        person: const Person(id: 'u-s', name: 'X'),
        status: FriendshipStatus.pending,
        iAmSender: false,
      );
      final accepted = Friendship(
        id: 'c',
        person: const Person(id: 'u-s', name: 'X'),
        status: FriendshipStatus.accepted,
        iAmSender: false,
      );
      expect(FriendsData([sent, asked]).relationTo('u-s'), Relation.requested);
      expect(FriendsData([asked, sent]).relationTo('u-s'), Relation.requested);
      expect(
        FriendsData([sent, asked, accepted]).relationTo('u-s'),
        Relation.friends,
      );
      expect(FriendsData([accepted, sent]).relationTo('u-s'), Relation.friends);
    });

    test('a request that was refused, and then the same person asks the user: '
        'asked (the user can accept), in any order of the rows', () {
      final refused = _row('r', 'X', FriendshipStatus.rejected);
      final asked = Friendship(
        id: 'a',
        person: const Person(id: 'u-r', name: 'X'),
        status: FriendshipStatus.pending,
        iAmSender: false,
      );
      expect(FriendsData([refused, asked]).relationTo('u-r'), Relation.asked);
      expect(FriendsData([asked, refused]).relationTo('u-r'), Relation.asked);
      // And once the person is accepted, friends wins over the old refusal.
      final accepted = asked.withStatus(FriendshipStatus.accepted);
      expect(
        FriendsData([refused, accepted]).relationTo('u-r'),
        Relation.friends,
      );
    });

    test('a refused request that the user sent and a new one that waits: '
        'requested, in any order (cannot happen with the backend, but the '
        'user must not be offered a second request)', () {
      final refused = _row('q', 'X', FriendshipStatus.rejected);
      final waiting = Friendship(
        id: 'w',
        person: const Person(id: 'u-q', name: 'X'),
        status: FriendshipStatus.pending,
        iAmSender: true,
      );
      expect(
        FriendsData([refused, waiting]).relationTo('u-q'),
        Relation.requested,
      );
      expect(
        FriendsData([waiting, refused]).relationTo('u-q'),
        Relation.requested,
      );
    });

    test('requestFrom gives the waiting request of a person, or null', () {
      expect(data.requestFrom('u-3')!.id, '3');
      expect(data.requestFrom('u-9'), isNull);
      expect(data.requestFrom('u-6'), isNull);
      expect(data.requestFrom('u-1'), isNull);
    });
  });

  test('withRow adds a row (a new request) and does not change the old '
      'data', () {
    final request = _row('n', 'Newbie', FriendshipStatus.pending);

    final next = data.withRow(request);

    // (Gus and Finn have a date; the new request has none, so it comes last.)
    expect(next.sent.map((row) => row.id), ['7', '6', 'n']);
    expect(next.relationTo('u-n'), Relation.requested);
    expect(data.relationTo('u-n'), Relation.none);
    expect(data.rows, hasLength(10));
  });
}
