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
}
