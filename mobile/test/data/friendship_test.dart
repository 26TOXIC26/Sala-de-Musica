import 'package:app/data/friendship.dart';
import 'package:app/data/person.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_backend.dart';

// One row of `GET users/friendships/`, seen from the user who is logged in.

Map<String, Object?> _row({
  String sender = 'me',
  String receiver = 'bob',
  String status = 'ACCEPTED',
}) {
  return friendshipRow(
    id: 'f1',
    senderId: sender,
    senderName: 'Me Myself',
    receiverId: receiver,
    receiverName: 'Bob Dylan',
    status: status,
    receiverAvatar: 'https://x.test/bob.png',
  );
}

void main() {
  test('I sent it: the other person is the receiver, with the name and the '
      'picture of the receiver', () {
    final friendship = Friendship.fromAnswer(_row(), myId: 'me');

    expect(
      friendship,
      Friendship(
        id: 'f1',
        person: const Person(
          id: 'bob',
          name: 'Bob Dylan',
          avatarUrl: 'https://x.test/bob.png',
        ),
        status: FriendshipStatus.accepted,
        iAmSender: true,
        createdAt: DateTime.utc(2026, 10, 18, 17, 33, 58, 522, 362),
      ),
    );
  });

  test('I received it: the other person is the sender', () {
    final friendship = Friendship.fromAnswer(
      _row(sender: 'bob', receiver: 'me'),
      myId: 'me',
    );

    expect(friendship!.person.id, 'bob');
    expect(friendship.person.name, 'Me Myself');
    expect(friendship.iAmSender, isFalse);
  });

  test('the 3 statuses, in any case, and another word is unknown', () {
    FriendshipStatus statusOf(String status) =>
        Friendship.fromAnswer(_row(status: status), myId: 'me')!.status;

    expect(statusOf('PENDING'), FriendshipStatus.pending);
    expect(statusOf('ACCEPTED'), FriendshipStatus.accepted);
    expect(statusOf('accepted'), FriendshipStatus.accepted);
    expect(statusOf('REJECTED'), FriendshipStatus.rejected);
    expect(statusOf('BLOCKED'), FriendshipStatus.unknown);
    expect(statusOf(''), FriendshipStatus.unknown);
  });

  test('a row that is not mine (neither side is me) is not a friendship', () {
    expect(
      Friendship.fromAnswer(
        _row(sender: 'x', receiver: 'y'),
        myId: 'me',
      ),
      isNull,
    );
  });

  test('a row with no id, or with no other person, is not a friendship', () {
    expect(Friendship.fromAnswer({..._row(), 'id': null}, myId: 'me'), isNull);
    expect(Friendship.fromAnswer({..._row(), 'id': ''}, myId: 'me'), isNull);
    expect(
      Friendship.fromAnswer({..._row(), 'receiver': ''}, myId: 'me'),
      isNull,
    );
    expect(Friendship.fromAnswer(_row(), myId: ''), isNull);
    // Even when the row has no sender either (an empty id is no user).
    expect(Friendship.fromAnswer(_row(sender: ''), myId: ''), isNull);
  });

  test('something that is not a row is not a friendship', () {
    for (final body in [null, 'text', 5, <Object?>[], true]) {
      expect(Friendship.fromAnswer(body, myId: 'me'), isNull, reason: '$body');
    }
  });

  test('a name that is not written is "Someone", with or without spaces', () {
    for (final name in [null, '', '   ', 5]) {
      final friendship = Friendship.fromAnswer({
        ..._row(),
        'receiver_name': name,
      }, myId: 'me');
      expect(friendship!.person.name, 'Someone', reason: '$name');
    }
  });

  test('the name is read without the spaces around it', () {
    final friendship = Friendship.fromAnswer({
      ..._row(),
      'receiver_name': '  Bob  ',
    }, myId: 'me');

    expect(friendship!.person.name, 'Bob');
  });

  test('a picture that is not written is no picture', () {
    for (final picture in [null, '', '  ', 7]) {
      final friendship = Friendship.fromAnswer({
        ..._row(),
        'receiver_avatar': picture,
      }, myId: 'me');
      expect(friendship!.person.avatarUrl, isNull, reason: '$picture');
    }
  });

  test('the picture of the other side is the one that counts, not mine', () {
    final friendship = Friendship.fromAnswer({
      ..._row(),
      'sender_avatar': 'https://x.test/me.png',
    }, myId: 'me');

    expect(friendship!.person.avatarUrl, 'https://x.test/bob.png');
  });

  test('numbers as ids are read as text', () {
    final friendship = Friendship.fromAnswer({
      ..._row(sender: '7', receiver: '8'),
      'id': 3,
    }, myId: '7');

    expect(friendship!.id, '3');
    expect(friendship.person.id, '8');
  });

  test('two equal rows are equal, and toString shows the name and the '
      'status', () {
    final a = Friendship.fromAnswer(_row(), myId: 'me');
    final b = Friendship.fromAnswer(_row(), myId: 'me');

    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(
      a,
      isNot(Friendship.fromAnswer(_row(status: 'PENDING'), myId: 'me')),
    );
    expect(a.toString(), 'Friendship(Bob Dylan, accepted)');
    // The same person and status, but the other one sent it: not the same row.
    const person = Person(id: 'bob', name: 'Bob');
    expect(
      const Friendship(
        id: 'f',
        person: person,
        status: FriendshipStatus.accepted,
        iAmSender: true,
      ),
      isNot(
        const Friendship(
          id: 'f',
          person: person,
          status: FriendshipStatus.accepted,
          iAmSender: false,
        ),
      ),
    );
  });

  test('the date of the request is read, and a date that is not good is not '
      'known', () {
    expect(
      Friendship.fromAnswer(_row(), myId: 'me')!.createdAt,
      DateTime.utc(2026, 10, 18, 17, 33, 58, 522, 362),
    );
    for (final date in [null, '', 'yesterday', 5]) {
      expect(
        Friendship.fromAnswer({
          ..._row(),
          'created_at': date,
        }, myId: 'me')!.createdAt,
        isNull,
        reason: '$date',
      );
    }
  });

  test('withStatus changes the status only', () {
    final friendship = Friendship.fromAnswer(
      _row(status: 'PENDING', sender: 'bob', receiver: 'me'),
      myId: 'me',
    )!;

    final accepted = friendship.withStatus(FriendshipStatus.accepted);

    expect(accepted.status, FriendshipStatus.accepted);
    expect(accepted.id, friendship.id);
    expect(accepted.person, friendship.person);
    expect(accepted.iAmSender, friendship.iAmSender);
    expect(accepted.createdAt, friendship.createdAt);
    expect(friendship.status, FriendshipStatus.pending);
  });

  test('the date is part of the equality', () {
    final a = Friendship.fromAnswer(_row(), myId: 'me');
    final b = Friendship.fromAnswer({
      ..._row(),
      'created_at': '2026-10-19T00:00:00Z',
    }, myId: 'me');
    expect(a, isNot(b));
  });

  group('the Premium mark of the other person (bonus VI.3)', () {
    test('I sent it: the mark of the receiver is the one of the person', () {
      final row = friendshipRow(
        id: 'f1',
        senderId: 'me',
        senderName: 'Me Myself',
        receiverId: 'bob',
        receiverName: 'Bob Dylan',
        senderPremium: false,
        receiverPremium: true,
      );

      expect(Friendship.fromAnswer(row, myId: 'me')!.person.premium, isTrue);
    });

    test('I received it: the mark of the sender is the one of the person', () {
      final row = friendshipRow(
        id: 'f1',
        senderId: 'bob',
        senderName: 'Bob Dylan',
        receiverId: 'me',
        receiverName: 'Me Myself',
        senderPremium: true,
        receiverPremium: false,
      );

      expect(Friendship.fromAnswer(row, myId: 'me')!.person.premium, isTrue);
    });

    test('my own mark is not the mark of the other person', () {
      final row = friendshipRow(
        id: 'f1',
        senderId: 'me',
        senderName: 'Me Myself',
        receiverId: 'bob',
        receiverName: 'Bob Dylan',
        senderPremium: true,
        receiverPremium: false,
      );

      expect(Friendship.fromAnswer(row, myId: 'me')!.person.premium, isFalse);
    });

    test('an older backend that says nothing gives a Free person', () {
      final row = Map<String, Object?>.of(_row())
        ..remove('sender_is_premium')
        ..remove('receiver_is_premium');

      expect(Friendship.fromAnswer(row, myId: 'me')!.person.premium, isFalse);
    });
  });
}
