import 'dart:async';
import 'dart:convert';

import 'package:app/core/api/api_client.dart';
import 'package:app/core/api/api_exception.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:app/data/auth_controller.dart';
import 'package:app/data/auth_session.dart';
import 'package:app/data/friends_controller.dart';
import 'package:app/data/friends_data.dart';
import 'package:app/data/friendship.dart';
import 'package:app/data/my_profile_controller.dart';
import 'package:app/data/person.dart';
import 'package:app/data/token_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_backend.dart';
import '../helpers/memory_token_store.dart';
import '../helpers/pump_app.dart';

// The friends of the user who is logged in (mini phase 2.12): they load when a page
// asks for them, they stay in memory, *Try again* loads them again, and a new
// login starts again from nothing.

const _alice = AuthSession(accessToken: 'access-1', refreshToken: 'refresh-1');
const _bob = AuthSession(accessToken: 'access-9', refreshToken: 'refresh-9');

class _App {
  _App(this.container, this.backend);

  final ProviderContainer container;
  final FakeAuthBackend backend;

  AsyncValue<FriendsData> get friends => container.read(friendsProvider);

  /// Waits until the friends are not loading any more.
  Future<void> loaded() async {
    final giveUp = DateTime.now().add(const Duration(seconds: 3));
    while (friends.isLoading && DateTime.now().isBefore(giveUp)) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    await pumpEventQueue();
  }
}

Future<_App> _start({FakeAuthBackend? backend}) async {
  final fake = backend ?? FakeAuthBackend();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(await fakePreferences()),
      clientInfoProvider.overrideWithValue(fakeClientInfo),
      httpClientAdapterProvider.overrideWithValue(fake.adapter),
      tokenStoreProvider.overrideWithValue(MemoryTokenStore(_alice)),
    ],
  );
  addTearDown(container.dispose);
  await container.read(authControllerProvider.future);
  return _App(container, fake);
}

Future<_App> _loaded({FakeAuthBackend? backend}) async {
  final app = await _start(backend: backend);
  app.container.listen(friendsProvider, (_, _) {});
  await app.loaded();
  return app;
}

Future<ResponseBody> _serverIsOff(RequestOptions options) async {
  throw DioException.connectionError(
    requestOptions: options,
    reason: 'The server is off (a fake, for the test).',
  );
}

void main() {
  group('the first load', () {
    test('the first read loads the profile (for my id) and the friendships, '
        'and the friends come', () async {
      final app = await _start();

      expect(app.backend.friendshipsCalls, 0, reason: 'nothing asked yet');
      expect(app.friends.isLoading, isTrue);
      app.container.listen(friendsProvider, (_, _) {});
      await app.loaded();

      expect(app.backend.profileCalls, 1);
      expect(app.backend.friendshipsCalls, 1);
      expect(app.friends.hasValue, isTrue);
    });

    test('only the accepted ones are friends, whoever sent the request, in the '
        'order of the names (the case does not matter)', () async {
      final app = await _loaded();

      expect(app.friends.value!.friends.map((person) => person.name), [
        'Bob Dylan',
        'dina Lopez',
      ]);
      expect(app.friends.value!.friends.map((person) => person.id), [
        'u-bob',
        'u-dina',
      ]);
      expect(
        app.friends.value!.friends.last.avatarUrl,
        'https://example.com/dina.png',
      );
    });

    test('the order is the one of the names, not the one of the backend, and a '
        'capital letter does not come first', () async {
      final backend = FakeAuthBackend()
        ..friendships = [
          for (final name in ['Zed', 'adam', 'Bea', 'cleo'])
            friendshipRow(
              id: 'f-$name',
              senderId: sampleUserId,
              senderName: 'Maya Lin',
              receiverId: 'u-$name',
              receiverName: name,
            ),
        ];
      final app = await _loaded(backend: backend);

      expect(app.friends.value!.friends.map((person) => person.name), [
        'adam',
        'Bea',
        'cleo',
        'Zed',
      ]);
    });

    test('the call carries the token of the login', () async {
      final app = await _loaded();

      expect(
        app.backend.log,
        contains('GET users/friendships/ Bearer access-1'),
      );
    });

    test('no friend: an empty list (not an error)', () async {
      final backend = FakeAuthBackend()..friendships = [];
      final app = await _loaded(backend: backend);

      expect(app.friends.value!.friends, isEmpty);
      expect(app.friends.hasError, isFalse);
    });

    test('only waiting or refused requests: an empty list', () async {
      final backend = FakeAuthBackend()
        ..friendships = sampleFriendships().sublist(2);
      final app = await _loaded(backend: backend);

      expect(app.friends.value!.friends, isEmpty);
    });

    test('the friends stay in memory: reading them again does not call the '
        'backend again', () async {
      final app = await _loaded();

      app.container.read(friendsProvider);
      await pumpEventQueue();

      expect(app.backend.friendshipsCalls, 1);
      expect(app.backend.profileCalls, 1);
    });

    test('a profile that is already loaded is not loaded again', () async {
      final app = await _start();
      app.container.listen(myProfileProvider, (_, _) {});
      await pumpEventQueue();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(app.backend.profileCalls, 1);

      app.container.listen(friendsProvider, (_, _) {});
      await app.loaded();

      expect(app.backend.profileCalls, 1);
      expect(app.backend.friendshipsCalls, 1);
    });
  });

  group('a problem', () {
    test(
      'the server is off for the friendships: the exception says so',
      () async {
        final backend = FakeAuthBackend()..friendshipsAnswer = _serverIsOff;
        final app = await _loaded(backend: backend);

        expect(
          app.friends.error,
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.noNetwork,
          ),
        );
      },
    );

    test('the profile fails: the friends fail with the same problem, and no '
        'friendship is asked', () async {
      final backend = FakeAuthBackend()..profileAnswer = _serverIsOff;
      final app = await _loaded(backend: backend);

      expect(
        app.friends.error,
        isA<ApiException>().having(
          (e) => e.kind,
          'kind',
          ApiErrorKind.noNetwork,
        ),
      );
      expect(app.backend.friendshipsCalls, 0);
    });

    test('it does not try again by itself', () async {
      final backend = FakeAuthBackend()..friendshipsAnswer = _serverIsOff;
      final app = await _loaded(backend: backend);

      await Future<void>.delayed(const Duration(seconds: 2));

      expect(app.backend.friendshipsCalls, 1);
    });
  });

  group('reload (Try again)', () {
    test(
      'after a problem, the same call is made again and the friends come',
      () async {
        var serverIsBack = false;
        final backend = FakeAuthBackend()
          ..friendshipsAnswer = (options) async {
            if (!serverIsBack) return _serverIsOff(options);
            return jsonAnswer(jsonEncode(sampleFriendships()), 200);
          };
        final app = await _loaded(backend: backend);
        expect(app.friends.hasError, isTrue);

        serverIsBack = true;
        final reloading = app.container.read(friendsProvider.notifier).reload();
        expect(app.friends.isLoading, isTrue);
        await reloading;

        expect(app.friends.value!.friends, hasLength(2));
        expect(app.backend.friendshipsCalls, 2);
      },
    );

    test('when the profile had failed, Try again loads it first', () async {
      var serverIsBack = false;
      final backend = FakeAuthBackend()
        ..profileAnswer = (options) async {
          if (!serverIsBack) return _serverIsOff(options);
          return jsonAnswer(jsonEncode(sampleProfile()), 200);
        };
      final app = await _loaded(backend: backend);
      expect(app.friends.hasError, isTrue);

      serverIsBack = true;
      await app.container.read(friendsProvider.notifier).reload();
      // The profile that comes makes the friends load by themselves too.
      await app.loaded();

      expect(app.friends.value!.friends, hasLength(2));
      expect(app.backend.profileCalls, 2);
    });

    test('a second problem is a problem again', () async {
      final backend = FakeAuthBackend()..friendshipsAnswer = _serverIsOff;
      final app = await _loaded(backend: backend);

      await app.container.read(friendsProvider.notifier).reload();

      expect(app.friends.hasError, isTrue);
      expect(app.backend.friendshipsCalls, 2);
    });
  });

  group('refresh (a page opens again)', () {
    // The user (Maya) asked Gus and nobody answered yet.
    Map<String, Object?> gus(String status) => friendshipRow(
      id: 'f-9',
      senderId: sampleUserId,
      senderName: 'Maya Lin',
      receiverId: 'u-gus',
      receiverName: 'Gus Hill',
      status: status,
    );

    test('a request of the user that the person refused meanwhile: it is '
        'declined now, with no spinner on the way', () async {
      final backend = FakeAuthBackend()
        ..friendships = [...sampleFriendships(), gus('PENDING')];
      final app = await _loaded(backend: backend);
      expect(app.friends.value!.relationTo('u-gus'), Relation.requested);

      // Gus says no, on his phone.
      backend.friendships = [...sampleFriendships(), gus('REJECTED')];
      final refreshing = app.container.read(friendsProvider.notifier).refresh();
      expect(app.friends.isLoading, isFalse, reason: 'the old data stays');
      expect(app.friends.value!.relationTo('u-gus'), Relation.requested);
      await refreshing;

      expect(app.friends.value!.relationTo('u-gus'), Relation.declined);
      expect(app.backend.friendshipsCalls, 2);
    });

    test('a request of the user that the person accepted meanwhile: a friend '
        'now', () async {
      final backend = FakeAuthBackend()
        ..friendships = [...sampleFriendships(), gus('PENDING')];
      final app = await _loaded(backend: backend);

      backend.friendships = [...sampleFriendships(), gus('ACCEPTED')];
      await app.container.read(friendsProvider.notifier).refresh();

      expect(app.friends.value!.relationTo('u-gus'), Relation.friends);
      expect(
        app.friends.value!.friends.map((person) => person.name),
        contains('Gus Hill'),
      );
    });

    test('nothing changed: the same data, no new state', () async {
      final app = await _loaded();
      final before = app.friends.value;
      var changes = 0;
      app.container.listen(friendsProvider, (_, _) => changes++);

      await app.container.read(friendsProvider.notifier).refresh();

      expect(identical(app.friends.value, before), isTrue);
      expect(changes, 0);
    });

    test('a problem is ignored: the data that is there stays', () async {
      final backend = FakeAuthBackend();
      final app = await _loaded(backend: backend);
      backend.friendshipsAnswer = _serverIsOff;

      await app.container.read(friendsProvider.notifier).refresh();

      expect(app.friends.hasError, isFalse);
      expect(app.friends.value!.friends, hasLength(2));
    });

    test(
      'while the first load runs, or after it failed, it does nothing',
      () async {
        final backend = FakeAuthBackend()..friendshipsAnswer = _serverIsOff;
        final app = await _loaded(backend: backend);
        expect(app.friends.hasError, isTrue);

        await app.container.read(friendsProvider.notifier).refresh();

        expect(app.friends.hasError, isTrue);
        expect(backend.friendshipsCalls, 1);
      },
    );

    test('a read that began before the user sent a request does not undo '
        'it', () async {
      final backend = FakeAuthBackend();
      final app = await _loaded(backend: backend);
      // The quiet read waits for its answer (the old list, without Gus).
      final slow = Completer<ResponseBody>();
      backend.friendshipsAnswer = (options) => slow.future;
      final notifier = app.container.read(friendsProvider.notifier);
      final refreshing = notifier.refresh();

      // Meanwhile the user asks Gus: the new row is in the data at once.
      await notifier.sendRequest(const Person(id: 'u-gus', name: 'Gus Hill'));
      expect(app.friends.value!.relationTo('u-gus'), Relation.requested);

      slow.complete(jsonAnswer(jsonEncode(sampleFriendships()), 200));
      await refreshing;

      expect(app.friends.value!.relationTo('u-gus'), Relation.requested);
    });
  });

  group('who is logged in', () {
    test('a log out and a log in as another user load the friends again, '
        'with the id of the new user', () async {
      final app = await _loaded();
      expect(app.friends.value!.friends, hasLength(2));

      await app.container.read(authControllerProvider.notifier).signOut();
      await pumpEventQueue();
      app.backend
        ..profile = {...sampleProfile(), 'id': 'u-bob', 'display_name': 'Bob'}
        ..validAccess = 'access-9'
        ..validRefresh = 'refresh-9';
      await app.container.read(authControllerProvider.notifier).signIn(_bob);
      await pumpEventQueue();
      await app.loaded();

      // For Bob, the row f-1 (Maya -> Bob) is a friend: Maya.
      expect(app.friends.value!.friends.map((person) => person.name), [
        'Maya Lin',
      ]);
      expect(app.backend.log.last, 'GET users/friendships/ Bearer access-9');
    });

    test('a log out and a log in as the same user load the friends again '
        '(a new login is a new start)', () async {
      final app = await _loaded();
      expect(app.backend.friendshipsCalls, 1);

      await app.container.read(authControllerProvider.notifier).signOut();
      await pumpEventQueue();
      await app.container.read(authControllerProvider.notifier).signIn(_alice);
      await pumpEventQueue();
      await app.loaded();

      expect(app.backend.friendshipsCalls, 2);
      expect(app.friends.value!.friends, hasLength(2));
    });

    test(
      'a renewed token (the same user) does not load the friends again',
      () async {
        final app = await _loaded();

        await app.container
            .read(authControllerProvider.notifier)
            .signIn(
              const AuthSession(
                accessToken: 'access-2',
                refreshToken: 'refresh-2',
              ),
            );
        await pumpEventQueue();
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(app.backend.friendshipsCalls, 1);
      },
    );

    test('saving the profile does not load the friends again', () async {
      final app = await _loaded();

      await app.container.read(myProfileProvider.notifier).save({
        'public_bio': 'A new bio',
      });
      await pumpEventQueue();
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(app.backend.friendshipsCalls, 1);
      expect(app.friends.value!.friends, hasLength(2));
    });

    test(
      'a new server address loads the friends again, from the new server',
      () async {
        final app = await _loaded();

        await app.container
            .read(serverAddressProvider.notifier)
            .save('http://192.168.1.20:8000');
        await pumpEventQueue();
        await app.loaded();

        expect(app.backend.friendshipsCalls, 2);
        expect(
          app.backend.adapter.requests.last.uri.toString(),
          startsWith('http://192.168.1.20:8000/api/'),
        );
      },
    );

    test(
      'an answer that comes late for the first user is not put in the list of '
      'the second one',
      () async {
        final answer = Completer<void>();
        final backend = FakeAuthBackend();
        var calls = 0;
        backend.friendshipsAnswer = (options) async {
          calls++;
          // The 2nd call is the reload of the first user: it answers late.
          if (calls == 2) await answer.future;
          return jsonAnswer(jsonEncode(backend.friendships), 200);
        };
        final app = await _loaded(backend: backend);

        final reloading = app.container.read(friendsProvider.notifier).reload();
        await pumpEventQueue();
        await app.container.read(authControllerProvider.notifier).signOut();
        await pumpEventQueue();
        backend
          ..profile = {...sampleProfile(), 'id': 'u-bob', 'display_name': 'Bob'}
          ..validAccess = 'access-9'
          ..validRefresh = 'refresh-9';
        await app.container.read(authControllerProvider.notifier).signIn(_bob);
        await pumpEventQueue();
        await app.loaded();
        expect(app.friends.value!.friends.map((person) => person.name), [
          'Maya Lin',
        ]);

        backend.friendships = [];
        answer.complete();
        await reloading;
        await pumpEventQueue();

        expect(app.friends.value!.friends.map((person) => person.name), [
          'Maya Lin',
        ]);
      },
    );
  });

  group('answering a request', () {
    // The request of Cara (row f-3) waits for the user.
    Friendship cara(_App app) => app.friends.value!.received.single;

    test('accept: the backend is asked, and Cara is a friend at once, with no '
        'new GET', () async {
      final app = await _loaded();

      await app.container.read(friendsProvider.notifier).accept(cara(app));

      expect(app.backend.answers, ['accept f-3']);
      expect(app.friends.value!.friends.map((person) => person.name), [
        'Bob Dylan',
        'Cara Nel',
        'dina Lopez',
      ]);
      expect(app.friends.value!.received, isEmpty);
      expect(app.backend.friendshipsCalls, 1);
    });

    test('reject: the request goes away, and Cara is not a friend', () async {
      final app = await _loaded();

      await app.container.read(friendsProvider.notifier).reject(cara(app));

      expect(app.backend.answers, ['reject f-3']);
      expect(app.friends.value!.received, isEmpty);
      expect(app.friends.value!.friends, hasLength(2));
    });

    test('a refusal of the backend is thrown, and nothing changes', () async {
      final app = await _loaded();
      app.backend.answerAnswer = (options) async =>
          jsonAnswer('{"error": "Only the recipient can accept."}', 403);

      await expectLater(
        app.container.read(friendsProvider.notifier).accept(cara(app)),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.forbidden,
          ),
        ),
      );

      expect(app.friends.value!.received, hasLength(1));
      expect(app.friends.value!.friends, hasLength(2));
    });

    test('a server that is off is thrown, and nothing changes', () async {
      final app = await _loaded();
      app.backend.answerAnswer = _serverIsOff;

      await expectLater(
        app.container.read(friendsProvider.notifier).reject(cara(app)),
        throwsA(isA<ApiException>()),
      );

      expect(app.friends.value!.received, hasLength(1));
    });

    test('an answer that comes late for the first user is not put in the data '
        'of the second one', () async {
      final answer = Completer<void>();
      // Bob asked the user (row f-9): the user is the receiver, and Bob the sender.
      final backend = FakeAuthBackend()
        ..friendships = [
          friendshipRow(
            id: 'f-9',
            senderId: 'u-bob',
            senderName: 'Bob Dylan',
            receiverId: sampleUserId,
            receiverName: 'Maya Lin',
            status: 'PENDING',
          ),
        ];
      final app = await _loaded(backend: backend);
      final request = app.friends.value!.received.single;
      backend.answerAnswer = (options) async {
        await answer.future;
        return jsonAnswer('{"message": "ok"}', 200);
      };

      final accepting = app.container
          .read(friendsProvider.notifier)
          .accept(request);
      await pumpEventQueue();
      await app.container.read(authControllerProvider.notifier).signOut();
      await pumpEventQueue();
      backend
        ..profile = {...sampleProfile(), 'id': 'u-bob', 'display_name': 'Bob'}
        ..validAccess = 'access-9'
        ..validRefresh = 'refresh-9';
      await app.container.read(authControllerProvider.notifier).signIn(_bob);
      await pumpEventQueue();
      await app.loaded();
      // For Bob the same row is a request that he sent, and nobody answered.
      expect(app.friends.value!.sent.single.id, 'f-9');
      expect(app.friends.value!.friends, isEmpty);

      answer.complete();
      await accepting;
      await pumpEventQueue();

      // The answer of the first user did not make Maya a friend of Bob.
      expect(app.friends.value!.friends, isEmpty);
      expect(app.friends.value!.sent.single.id, 'f-9');
    });
  });

  group('asking a person to be a friend (mini phase 2.15)', () {
    const finn = Person(id: 'u-finn', name: 'Finn Park');

    test('the backend is asked, and the request is in the data at once (sent, '
        'not a friend), with no new GET', () async {
      final app = await _loaded();

      await app.container.read(friendsProvider.notifier).sendRequest(finn);

      expect(app.backend.requestsSent, ['u-finn']);
      final data = app.friends.value!;
      expect(data.relationTo('u-finn'), Relation.requested);
      expect(data.sent.map((row) => row.person.name), ['Finn Park']);
      expect(data.sent.single.status, FriendshipStatus.pending);
      expect(data.friends.map((person) => person.name), [
        'Bob Dylan',
        'dina Lopez',
      ]);
      expect(data.received.map((row) => row.person.name), ['Cara Nel']);
      expect(app.backend.friendshipsCalls, 1);
    });

    test('a person who already has a request: the crash of the backend (500) '
        'is thrown, and nothing changes', () async {
      final app = await _loaded();
      final notifier = app.container.read(friendsProvider.notifier);
      await notifier.sendRequest(finn);

      await expectLater(
        notifier.sendRequest(finn),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.server,
          ),
        ),
      );

      expect(app.friends.value!.sent, hasLength(1));
    });

    test('a person that the backend does not know (400) is thrown, and '
        'nothing changes', () async {
      final app = await _loaded();

      await expectLater(
        app.container
            .read(friendsProvider.notifier)
            .sendRequest(const Person(id: 'u-ghost', name: 'Ghost')),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.invalid,
          ),
        ),
      );

      expect(app.friends.value!.sent, isEmpty);
      expect(app.friends.value!.rows, hasLength(4));
    });

    test('a server that is off is thrown, and nothing changes', () async {
      final app = await _loaded();
      app.backend.sendAnswer = _serverIsOff;

      await expectLater(
        app.container.read(friendsProvider.notifier).sendRequest(finn),
        throwsA(isA<ApiException>()),
      );

      expect(app.friends.value!.sent, isEmpty);
    });

    test('an answer that comes late for the first user is not put in the data '
        'of the second one', () async {
      final answer = Completer<void>();
      final app = await _loaded();
      app.backend.sendAnswer = (options) async {
        await answer.future;
        return jsonAnswer(
          jsonEncode(
            friendshipRow(
              id: 'f-late',
              senderId: sampleUserId,
              senderName: 'Maya Lin',
              receiverId: 'u-finn',
              receiverName: 'Finn Park',
              status: 'PENDING',
            ),
          ),
          201,
        );
      };

      final asking = app.container
          .read(friendsProvider.notifier)
          .sendRequest(finn);
      await pumpEventQueue();
      await app.container.read(authControllerProvider.notifier).signOut();
      await pumpEventQueue();
      app.backend
        ..sendAnswer = null
        ..profile = {...sampleProfile(), 'id': 'u-bob', 'display_name': 'Bob'}
        ..validAccess = 'access-9'
        ..validRefresh = 'refresh-9';
      await app.container.read(authControllerProvider.notifier).signIn(_bob);
      await pumpEventQueue();
      await app.loaded();
      expect(app.friends.value!.relationTo('u-finn'), Relation.none);

      answer.complete();
      await asking;
      await pumpEventQueue();

      // The request of the first user is not a request of the second one.
      expect(app.friends.value!.relationTo('u-finn'), Relation.none);
      expect(app.friends.value!.sent, isEmpty);
    });
  });
}
