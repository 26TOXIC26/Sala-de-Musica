import 'dart:convert';

import 'package:app/core/api/api_client.dart';
import 'package:app/core/api/api_exception.dart';
import 'package:app/data/friends_repository.dart';
import 'package:app/data/friendship.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_backend.dart';
import '../helpers/fake_http_adapter.dart';
import '../helpers/pump_app.dart';

FriendsRepository _repositoryWith(FakeHttpAdapter adapter) {
  final dio = createDio(
    serverAddress: 'http://localhost:8000',
    clientInfo: fakeClientInfo,
    adapter: adapter,
  );
  return FriendsRepository(dio);
}

void main() {
  test(
    'asks GET users/friendships/ and gives the rows, seen from me',
    () async {
      final adapter = FakeHttpAdapter(
        (options) async => jsonAnswer(
          '[{"id": "f1", "sender": "me", "sender_name": "Me", "sender_avatar": null, '
          '"receiver": "bob", "receiver_name": "Bob", "receiver_avatar": null, '
          '"status": "ACCEPTED", "created_at": "2026-10-18T17:33:58Z"}]',
          200,
        ),
      );

      final rows = await _repositoryWith(adapter).fetchFriendships(myId: 'me');

      final request = adapter.requests.single;
      expect(request.method, 'GET');
      expect(
        request.uri.toString(),
        'http://localhost:8000/api/users/friendships/',
      );
      expect(rows, hasLength(1));
      expect(rows.single.person.name, 'Bob');
      expect(rows.single.status, FriendshipStatus.accepted);
    },
  );

  test('an empty list is no friendship', () async {
    final adapter = FakeHttpAdapter.answers(200, '[]');

    expect(
      await _repositoryWith(adapter).fetchFriendships(myId: 'me'),
      isEmpty,
    );
  });

  test('all the statuses come, and a row that is not mine or is broken is '
      'left out', () async {
    final backend = FakeAuthBackend();
    final sent = [
      ...sampleFriendships(),
      friendshipRow(
        id: 'x',
        senderId: 'a',
        senderName: 'A',
        receiverId: 'b',
        receiverName: 'B',
      ),
    ];
    // (This repository has no login of its own: the fake answers anyway.)
    backend.friendshipsAnswer = (options) async =>
        jsonAnswer(jsonEncode(sent), 200);
    final dio = createDio(
      serverAddress: 'http://localhost:8000',
      clientInfo: fakeClientInfo,
      adapter: backend.adapter,
    );

    final rows = await FriendsRepository(dio)
        .fetchFriendships(myId: sampleUserId);

    expect(rows.map((row) => row.status), [
      FriendshipStatus.accepted,
      FriendshipStatus.accepted,
      FriendshipStatus.pending,
      FriendshipStatus.rejected,
    ]);
  });

  test('a login that is dead (401) says so', () async {
    final adapter = FakeHttpAdapter.answers(
      401,
      '{"detail": "Given token not valid for any token type"}',
    );

    await expectLater(
      _repositoryWith(adapter).fetchFriendships(myId: 'me'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.kind,
          'kind',
          ApiErrorKind.unauthorized,
        ),
      ),
    );
  });

  test('a crash of the backend (500) is a server problem', () async {
    final adapter = FakeHttpAdapter.answers(
      500,
      '<html>Server Error</html>',
      'text/html',
    );

    await expectLater(
      _repositoryWith(adapter).fetchFriendships(myId: 'me'),
      throwsA(
        isA<ApiException>().having((e) => e.kind, 'kind', ApiErrorKind.server),
      ),
    );
  });

  test('no server: the exception says so', () async {
    await expectLater(
      _repositoryWith(FakeHttpAdapter.down()).fetchFriendships(myId: 'me'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.kind,
          'kind',
          ApiErrorKind.noNetwork,
        ),
      ),
    );
  });

  test('an answer that is not a list is an unknown problem', () async {
    for (final body in ['{}', '{"results": []}', '"hello"', '5']) {
      await expectLater(
        _repositoryWith(FakeHttpAdapter.answers(200, body))
            .fetchFriendships(myId: 'me'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.unknown,
          ),
        ),
        reason: body,
      );
    }
  });

  group('answerRequest', () {
    test('accept: POST users/friendships/{id}/accept/', () async {
      final adapter = FakeHttpAdapter.answers(200, '{"message": "ok"}');

      await _repositoryWith(adapter).answerRequest('f-3', accept: true);

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(
        request.uri.toString(),
        'http://localhost:8000/api/users/friendships/f-3/accept/',
      );
    });

    test('reject: POST users/friendships/{id}/reject/', () async {
      final adapter = FakeHttpAdapter.answers(200, '{"message": "ok"}');

      await _repositoryWith(adapter).answerRequest('f-3', accept: false);

      expect(
        adapter.requests.single.uri.toString(),
        'http://localhost:8000/api/users/friendships/f-3/reject/',
      );
    });

    test('the sender cannot answer: the 403 comes as a forbidden problem with '
        'the sentence of the backend', () async {
      final adapter = FakeHttpAdapter.answers(
        403,
        '{"error": "Only the recipient can accept a friend request."}',
      );

      await expectLater(
        _repositoryWith(adapter).answerRequest('f-3', accept: true),
        throwsA(
          isA<ApiException>()
              .having((e) => e.kind, 'kind', ApiErrorKind.forbidden)
              .having(
                (e) => e.message,
                'message',
                'Only the recipient can accept a friend request.',
              ),
        ),
      );
    });

    test(
      'a request that does not exist (404) and no server are problems',
      () async {
        await expectLater(
          _repositoryWith(
            FakeHttpAdapter.answers(404, '{"detail": "Not found."}'),
          ).answerRequest('x', accept: true),
          throwsA(
            isA<ApiException>().having(
              (e) => e.kind,
              'kind',
              ApiErrorKind.notFound,
            ),
          ),
        );
        await expectLater(
          _repositoryWith(FakeHttpAdapter.down())
              .answerRequest('x', accept: false),
          throwsA(
            isA<ApiException>().having(
              (e) => e.kind,
              'kind',
              ApiErrorKind.noNetwork,
            ),
          ),
        );
      },
    );
  });

  group('sendRequest', () {
    const created =
        '{"id": "f-9", "sender": "me", "sender_name": "Me", "sender_avatar": null, '
        '"receiver": "u-bob", "receiver_name": "Bob", "receiver_avatar": null, '
        '"status": "PENDING", "created_at": "2026-10-24T09:00:00Z"}';

    test('POST users/friendships/ with the receiver, and gives the new '
        'request seen from me', () async {
      final adapter = FakeHttpAdapter.answers(201, created);

      final request = await _repositoryWith(adapter)
          .sendRequest('u-bob', myId: 'me');

      final sent = adapter.requests.single;
      expect(sent.method, 'POST');
      expect(
        sent.uri.toString(),
        'http://localhost:8000/api/users/friendships/',
      );
      expect(sent.data, {'receiver': 'u-bob'});
      expect(request.id, 'f-9');
      expect(request.person.id, 'u-bob');
      expect(request.person.name, 'Bob');
      expect(request.status, FriendshipStatus.pending);
      expect(request.iAmSender, isTrue);
    });

    test('an answer that is not a request is an unknown problem', () async {
      for (final body in ['{}', '[]', '"ok"', '{"id": "x"}']) {
        await expectLater(
          _repositoryWith(FakeHttpAdapter.answers(201, body))
              .sendRequest('u-bob', myId: 'me'),
          throwsA(
            isA<ApiException>().having(
              (e) => e.kind,
              'kind',
              ApiErrorKind.unknown,
            ),
          ),
          reason: body,
        );
      }
    });

    test('a person that does not exist (400) is an invalid problem', () async {
      final adapter = FakeHttpAdapter.answers(
        400,
        '{"receiver": ["Invalid pk \\"x\\" - object does not exist."]}',
      );

      await expectLater(
        _repositoryWith(adapter).sendRequest('x', myId: 'me'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.invalid,
          ),
        ),
      );
    });

    test('a second request to the same person (the backend crashes: 500 '
        'with a page of HTML) is a server problem', () async {
      final adapter = FakeHttpAdapter.answers(
        500,
        '<html>IntegrityError</html>',
        'text/html',
      );

      await expectLater(
        _repositoryWith(adapter).sendRequest('u-bob', myId: 'me'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.server,
          ),
        ),
      );
    });

    test('no server: the exception says so', () async {
      await expectLater(
        _repositoryWith(FakeHttpAdapter.down())
            .sendRequest('u-bob', myId: 'me'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.noNetwork,
          ),
        ),
      );
    });
  });
}
