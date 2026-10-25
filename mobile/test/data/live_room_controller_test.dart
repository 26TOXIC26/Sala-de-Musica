import 'dart:async';
import 'dart:convert';

import 'package:app/core/api/api_client.dart';
import 'package:app/core/api/api_exception.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:app/core/location/distance.dart';
import 'package:app/core/location/location_service.dart';
import 'package:app/data/auth_controller.dart';
import 'package:app/data/auth_session.dart';
import 'package:app/data/live_room_controller.dart';
import 'package:app/data/queue_track.dart';
import 'package:app/data/token_store.dart';
import 'package:app/data/track.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_backend.dart';
import '../helpers/fake_location_service.dart';
import '../helpers/memory_token_store.dart';
import '../helpers/pump_app.dart';

// The live room of one event (mini phase 4.14): the event and its queue load together
// when a page asks for them, a problem is the problem of either call, *Try again*
// loads them again, the rooms do not mix, and the room is dropped when nobody watches.

const _alice = AuthSession(accessToken: 'access-1', refreshToken: 'refresh-1');
const _seedId = '1e684429-2d40-4da5-8f23-37ad4b691cf7';

class _App {
  _App(this.container, this.backend);

  final ProviderContainer container;
  final FakeAuthBackend backend;

  /// Keeps the room alive (it is dropped when nobody listens).
  ProviderSubscription<AsyncValue<LiveRoomState>> watch(String id) {
    return container.listen(liveRoomProvider(id), (_, _) {});
  }

  AsyncValue<LiveRoomState> room(String id) =>
      container.read(liveRoomProvider(id));

  Future<void> loaded(String id) async {
    final giveUp = DateTime.now().add(const Duration(seconds: 3));
    while (room(id).isLoading && DateTime.now().isBefore(giveUp)) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    await pumpEventQueue();
  }
}

Future<_App> _start({
  FakeAuthBackend? backend,
  FakeLocationService? location,
}) async {
  final fake = backend ?? FakeAuthBackend();
  final container = ProviderContainer(
    overrides: [
      locationServiceProvider.overrideWithValue(
        location ?? FakeLocationService(const GeoPoint(48.8966, 2.3184)),
      ),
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

void main() {
  group('loading', () {
    test('nothing is asked until a page watches the room', () async {
      final app = await _start();

      expect(app.backend.roomCalls, 0);
      expect(app.backend.queueCalls, 0);
    });

    test(
      'the event and the queue load together, with the token of the login',
      () async {
        final app = await _start();
        app.watch(_seedId);

        expect(app.room(_seedId).isLoading, isTrue);
        await app.loaded(_seedId);

        expect(app.backend.roomCalls, 1);
        expect(app.backend.queueCalls, 1);
        expect(
          app.backend.log,
          contains('GET events/$_seedId/ Bearer access-1'),
        );
        expect(
          app.backend.log,
          contains('GET events/$_seedId/queue/ Bearer access-1'),
        );
        final state = app.room(_seedId).value!;
        expect(state.event.title, '42 School Rooftop Party');
        expect(state.queue.map((t) => t.title), [
          'Harder, Better, Faster, Stronger',
          'One More Time',
          'Around the World',
        ]);
      },
    );

    test('the queue keeps the order of the backend', () async {
      final backend = FakeAuthBackend()
        ..queues[_seedId] = [
          sampleQueueRow(id: 'x', title: 'X', score: 1),
          sampleQueueRow(id: 'y', title: 'Y', score: 9),
        ];
      final app = await _start(backend: backend);
      app.watch(_seedId);
      await app.loaded(_seedId);

      expect(app.room(_seedId).value!.queue.map((t) => t.title), ['X', 'Y']);
    });

    test('a room with no queue loads with an empty list', () async {
      final backend = FakeAuthBackend()..queues[_seedId] = [];
      final app = await _start(backend: backend);
      app.watch(_seedId);
      await app.loaded(_seedId);

      expect(app.room(_seedId).value!.queue, isEmpty);
    });

    test('two rooms do not mix', () async {
      final backend = FakeAuthBackend()
        ..events = [sampleEvent(), sampleEvent(id: 'b', title: 'Room B')]
        ..queues['b'] = [sampleQueueRow(id: 'only', title: 'Only song')];
      final app = await _start(backend: backend);
      app.watch(_seedId);
      app.watch('b');
      await app.loaded(_seedId);
      await app.loaded('b');

      expect(app.room(_seedId).value!.queue, hasLength(3));
      expect(app.room('b').value!.event.title, 'Room B');
      expect(app.room('b').value!.queue.single.title, 'Only song');
    });
  });

  group('problems', () {
    test('a room that does not exist is a 404, not found', () async {
      final app = await _start();
      app.watch('nope');
      await app.loaded('nope');

      final error = app.room('nope').error;
      expect(error, isA<ApiException>());
      expect((error! as ApiException).kind, ApiErrorKind.notFound);
    });

    test('a queue that fails is the problem of the room, also when the event is fine', () async {
      final backend = FakeAuthBackend()
        ..queueAnswer = (options) async =>
            jsonAnswer('{"detail": "Oops."}', 500);
      final app = await _start(backend: backend);
      app.watch(_seedId);
      await app.loaded(_seedId);

      expect(app.room(_seedId).hasError, isTrue);
      expect(
        (app.room(_seedId).error! as ApiException).kind,
        ApiErrorKind.server,
      );
    });

    test('a server that is off is no network', () async {
      final backend = FakeAuthBackend()
        ..roomAnswer = (options) async => throw DioException.connectionError(
          requestOptions: options,
          reason: 'The server is off (a fake, for the test).',
        );
      final app = await _start(backend: backend);
      app.watch(_seedId);
      await app.loaded(_seedId);

      expect(
        (app.room(_seedId).error! as ApiException).kind,
        ApiErrorKind.noNetwork,
      );
    });
  });

  group('reload', () {
    test('goes through loading and then gives the new data', () async {
      final backend = FakeAuthBackend();
      final app = await _start(backend: backend);
      app.watch(_seedId);
      await app.loaded(_seedId);
      expect(app.room(_seedId).value!.queue, hasLength(3));
      backend.queues[_seedId] = [sampleQueueRow(id: 'z', title: 'Z')];

      final reload = app.container
          .read(liveRoomProvider(_seedId).notifier)
          .reload();
      expect(app.room(_seedId).isLoading, isTrue);
      await reload;

      expect(app.backend.roomCalls, 2);
      expect(app.backend.queueCalls, 2);
      expect(app.room(_seedId).value!.queue.single.title, 'Z');
    });

    test('after a problem it recovers', () async {
      var fail = true;
      final backend = FakeAuthBackend()
        ..roomAnswer = (options) async {
          if (fail) return jsonAnswer('{"detail": "Oops."}', 500);
          return jsonAnswer(jsonEncode(sampleEvent()), 200);
        };
      final app = await _start(backend: backend);
      app.watch(_seedId);
      await app.loaded(_seedId);
      expect(app.room(_seedId).hasError, isTrue);

      fail = false;
      await app.container.read(liveRoomProvider(_seedId).notifier).reload();

      expect(app.room(_seedId).hasValue, isTrue);
      expect(app.room(_seedId).value!.event.title, '42 School Rooftop Party');
    });

    test(
      'a reload that is on its way when nobody watches any more breaks nothing',
      () async {
        final answer = Completer<ResponseBody>();
        final app = await _start();
        final subscription = app.watch(_seedId);
        await app.loaded(_seedId);
        app.backend.roomAnswer = (options) => answer.future;
        final reload = app.container
            .read(liveRoomProvider(_seedId).notifier)
            .reload();

        subscription.close();
        await pumpEventQueue();
        answer.complete(jsonAnswer(jsonEncode(sampleEvent()), 200));

        await expectLater(reload, completes);
      },
    );
  });

  group('the room is dropped when nobody watches', () {
    test('a new watcher loads it again (the votes are fresh)', () async {
      final app = await _start();
      final first = app.watch(_seedId);
      await app.loaded(_seedId);
      expect(app.backend.queueCalls, 1);

      first.close();
      await pumpEventQueue();
      app.watch(_seedId);
      await app.loaded(_seedId);

      expect(app.backend.queueCalls, 2);
      expect(app.backend.roomCalls, 2);
    });

    test('a second watcher at the same time shares the room', () async {
      final app = await _start();
      app.watch(_seedId);
      app.watch(_seedId);
      await app.loaded(_seedId);

      expect(app.backend.queueCalls, 1);
    });
  });

  group('vote (4.15)', () {
    const first = 'ce69a2ce-b929-47f5-9fcd-471153bee40a';
    const second = '804baef8-ed1e-4836-a5bd-7f51afa55ecc';
    const third = 'e22ca825-aff9-4d9f-8457-e8a2df094e8a';

    Future<_App> started({
      FakeAuthBackend? backend,
      FakeLocationService? location,
    }) async {
      final app = await _start(backend: backend, location: location);
      app.watch(_seedId);
      await app.loaded(_seedId);
      return app;
    }

    List<int> scores(_App app) =>
        app.room(_seedId).value!.queue.map((t) => t.score).toList();
    List<int> mine(_App app) =>
        app.room(_seedId).value!.queue.map((t) => t.myVote).toList();
    Future<String?> vote(_App app, String id) =>
        app.container.read(liveRoomProvider(_seedId).notifier).vote(id);

    test('a vote asks POST events/{id}/tracks/{row}/vote/ with the value 1 and the '
        'token', () async {
      final app = await started();

      final message = await vote(app, second);

      expect(message, isNull);
      expect(app.backend.votes, [
        {'value': 1, 'event': _seedId, 'row': second},
      ]);
      expect(
        app.backend.log,
        contains('POST events/$_seedId/tracks/$second/vote/ Bearer access-1'),
      );
    });

    test('a vote adds 1 and is mine', () async {
      final app = await started();

      await vote(app, second);

      expect(scores(app), [15, 13, 7]);
      expect(mine(app), [0, 1, 0]);
    });

    test('a vote for the first song keeps it first', () async {
      final app = await started();

      await vote(app, first);

      expect(scores(app), [16, 12, 7]);
      expect(mine(app), [1, 0, 0]);
      expect(
        app.room(_seedId).value!.queue.first.title,
        'Harder, Better, Faster, Stronger',
      );
    });

    test('the same button again takes the vote back', () async {
      final app = await started();
      await vote(app, second);

      await vote(app, second);

      expect(scores(app), [15, 12, 7]);
      expect(mine(app), [0, 0, 0]);
      expect(app.backend.votes, hasLength(2));
    });

    test('the score shows at once, before the backend answers', () async {
      final answer = Completer<ResponseBody>();
      final backend = FakeAuthBackend()
        ..voteAnswer = (options) => answer.future;
      final app = await started(backend: backend);

      final pending = vote(app, second);
      await pumpEventQueue();

      expect(scores(app), [15, 13, 7]);
      expect(mine(app), [0, 1, 0]);
      answer.complete(
        jsonAnswer(
          '{"track_id": "$second", "new_score": 13, "my_vote": 1}',
          200,
        ),
      );
      expect(await pending, isNull);
      expect(scores(app), [15, 13, 7]);
    });

    test('the answer of the backend wins: another user voted too', () async {
      final backend = FakeAuthBackend()
        ..voteAnswer = (options) async => jsonAnswer(
          '{"track_id": "$second", "new_score": 20, "my_vote": 1}',
          200,
        );
      final app = await started(backend: backend);

      await vote(app, second);

      expect(scores(app), [20, 15, 7]);
      expect(mine(app), [1, 0, 0]);
    });

    test('a song that gets more votes than the one above goes up', () async {
      final backend = FakeAuthBackend()
        ..queues[_seedId] = [
          sampleQueueRow(id: 'a', title: 'A', score: 5),
          sampleQueueRow(id: 'b', title: 'B', score: 5),
          sampleQueueRow(id: 'c', title: 'C', score: 1),
        ];
      final app = await started(backend: backend);

      await vote(app, 'b');

      expect(app.room(_seedId).value!.queue.map((t) => t.title), [
        'B',
        'A',
        'C',
      ]);
      expect(scores(app), [6, 5, 1]);
    });

    test(
      'songs with the same score keep the order of the time they were added',
      () async {
        final backend = FakeAuthBackend()
          ..queues[_seedId] = [
            sampleQueueRow(
              id: 'a',
              title: 'A',
              score: 5,
              addedAt: '2026-10-18T10:00:00Z',
            ),
            sampleQueueRow(
              id: 'b',
              title: 'B',
              score: 5,
              addedAt: '2026-10-18T10:01:00Z',
            ),
            sampleQueueRow(
              id: 'c',
              title: 'C',
              score: 5,
              addedAt: '2026-10-18T10:02:00Z',
            ),
          ]
          ..voteAnswer = (options) async => jsonAnswer(
            '{"track_id": "c", "new_score": 5, "my_vote": 0}',
            200,
          );
        final app = await started(backend: backend);

        await vote(app, 'c');

        expect(app.room(_seedId).value!.queue.map((t) => t.title), [
          'A',
          'B',
          'C',
        ]);
      },
    );

    test('a vote that the backend refuses: the sentence comes back, and the song goes '
        'back to what it was', () async {
      final backend = FakeAuthBackend()
        ..voteAnswer = (options) async => jsonAnswer(
          '{"error": "You are outside the event perimeter (120m away, max allowed 50m)."}',
          403,
        );
      final app = await started(backend: backend);

      final message = await vote(app, second);

      expect(
        message,
        'You are outside the event perimeter (120m away, max allowed 50m).',
      );
      expect(scores(app), [15, 12, 7]);
      expect(mine(app), [0, 0, 0]);
    });

    test('a refused vote takes back the vote that was on the song: it goes back to '
        'mine', () async {
      final backend = FakeAuthBackend()
        ..queues[_seedId] = [
          sampleQueueRow(id: 'a', score: 5, myVote: 1),
          sampleQueueRow(id: 'b', score: 4),
        ];
      final app = await started(backend: backend);
      backend.voteAnswer = (options) async =>
          jsonAnswer('{"error": "Nope."}', 403);

      final message = await vote(app, 'a');

      expect(message, 'Nope.');
      expect(scores(app), [5, 4]);
      expect(mine(app), [1, 0]);
    });

    test('a server that is off gives its sentence, and nothing changes', () async {
      final backend = FakeAuthBackend()
        ..voteAnswer = (options) async => throw DioException.connectionError(
          requestOptions: options,
          reason: 'The server is off (a fake, for the test).',
        );
      final app = await started(backend: backend);

      final message = await vote(app, second);

      expect(
        message,
        "Can't reach the server. Check your connection and the server address.",
      );
      expect(scores(app), [15, 12, 7]);
      expect(mine(app), [0, 0, 0]);
    });

    test(
      'a second tap on a song whose vote is on its way does nothing',
      () async {
        final answer = Completer<ResponseBody>();
        final backend = FakeAuthBackend()
          ..voteAnswer = (options) => answer.future;
        final app = await started(backend: backend);

        final first1 = vote(app, second);
        await pumpEventQueue();
        final second1 = await vote(app, second);

        expect(second1, isNull);
        expect(app.backend.votes, hasLength(1));
        answer.complete(
          jsonAnswer(
            '{"track_id": "$second", "new_score": 13, "my_vote": 1}',
            200,
          ),
        );
        await first1;
        expect(scores(app), [15, 13, 7]);
      },
    );

    test(
      'two different songs can have a vote on their way at the same time',
      () async {
        final app = await started();

        await Future.wait([vote(app, second), vote(app, third)]);

        expect(app.backend.votes, hasLength(2));
        expect(scores(app), [15, 13, 8]);
        expect(mine(app), [0, 1, 1]);
      },
    );

    test('after the answer the same song can be voted again', () async {
      final app = await started();
      await vote(app, third);

      await vote(app, third);
      await vote(app, third);

      expect(app.backend.votes, hasLength(3));
      expect(scores(app), [15, 12, 8]);
    });

    test('a song that is not in the queue does nothing', () async {
      final app = await started();

      final message = await vote(app, 'not-there');

      expect(message, isNull);
      expect(app.backend.votes, isEmpty);
    });

    test('a room that is not loaded does nothing', () async {
      final answer = Completer<ResponseBody>();
      final backend = FakeAuthBackend()
        ..roomAnswer = (options) => answer.future;
      final app = await _start(backend: backend);
      app.watch(_seedId);

      final message = await vote(app, second);

      expect(message, isNull);
      expect(app.backend.votes, isEmpty);
      answer.complete(jsonAnswer(jsonEncode(sampleEvent()), 200));
    });

    test(
      'a room with no location license does not ask for the position',
      () async {
        final location = FakeLocationService(const GeoPoint(0, 0));
        final app = await started(location: location);

        await vote(app, second);

        expect(location.calls, 0);
        expect(app.backend.votes.single.containsKey('latitude'), isFalse);
        expect(app.backend.votes.single.containsKey('longitude'), isFalse);
      },
    );

    test(
      'a room with the location license reads the position and sends it',
      () async {
        final backend = FakeAuthBackend()
          ..events = [sampleEvent(requiresGeoTimeLicense: true, radius: 300)];
        final location = FakeLocationService(const GeoPoint(48.8976, 2.3184));
        final app = await started(backend: backend, location: location);

        final message = await vote(app, second);

        expect(message, isNull);
        expect(location.calls, 1);
        expect(app.backend.votes.single['latitude'], 48.8976);
        expect(app.backend.votes.single['longitude'], 2.3184);
        expect(scores(app), [15, 13, 7]);
      },
    );

    test('outside the radius the backend says so, with the distance', () async {
      final backend = FakeAuthBackend()
        ..events = [sampleEvent(requiresGeoTimeLicense: true, radius: 50)];
      final location = FakeLocationService(const GeoPoint(48.9066, 2.3184));
      final app = await started(backend: backend, location: location);

      final message = await vote(app, second);

      expect(message, startsWith('You are outside the event perimeter ('));
      expect(message, endsWith('m away, max allowed 50m).'));
      expect(scores(app), [15, 12, 7]);
    });

    test(
      'the user says no to the location: its sentence, and nothing is sent',
      () async {
        final backend = FakeAuthBackend()
          ..events = [sampleEvent(requiresGeoTimeLicense: true)];
        final location = FakeLocationService(
          const LocationException(LocationProblem.denied),
        );
        final app = await started(backend: backend, location: location);

        final message = await vote(app, second);

        expect(message, 'This needs your location. Allow it and try again.');
        expect(app.backend.votes, isEmpty);
        expect(scores(app), [15, 12, 7]);
      },
    );

    test('after a location problem the song can be voted when the position is there', () async {
      final backend = FakeAuthBackend()
        ..events = [sampleEvent(requiresGeoTimeLicense: true, radius: 300)];
      final location = FakeLocationService(
        const LocationException(LocationProblem.servicesOff),
      );
      final app = await started(backend: backend, location: location);
      await vote(app, second);

      location.answer = const GeoPoint(48.8966, 2.3184);
      final message = await vote(app, second);

      expect(message, isNull);
      expect(scores(app), [15, 13, 7]);
    });

    test(
      'a room with the license but no venue: the position is read and sent',
      () async {
        final backend = FakeAuthBackend()
          ..events = [
            sampleEvent(
              requiresGeoTimeLicense: true,
              latitude: null,
              longitude: null,
            ),
          ];
        final location = FakeLocationService(const GeoPoint(1, 2));
        final app = await started(backend: backend, location: location);

        final message = await vote(app, second);

        expect(message, isNull);
        expect(location.calls, 1);
      },
    );

    test(
      'a reload while the vote is on its way: the answer is not put in the new '
      'room',
      () async {
        final answer = Completer<ResponseBody>();
        final backend = FakeAuthBackend();
        final app = await started(backend: backend);
        backend.voteAnswer = (options) => answer.future;

        final pending = vote(app, second);
        await pumpEventQueue();
        backend.voteAnswer = null;
        await app.container.read(liveRoomProvider(_seedId).notifier).reload();
        answer.complete(
          jsonAnswer(
            '{"track_id": "$second", "new_score": 99, "my_vote": 1}',
            200,
          ),
        );
        await pending;

        expect(scores(app), isNot(contains(99)));
      },
    );

    test(
      'rankQueue: the highest score first, the same score keeps its order',
      () {
        final queue = [
          QueueTrack(id: 'a', trackId: '1', title: 'A', artist: 'x', score: 1),
          QueueTrack(id: 'b', trackId: '2', title: 'B', artist: 'x', score: 3),
          QueueTrack(id: 'c', trackId: '3', title: 'C', artist: 'x', score: 1),
          QueueTrack(id: 'd', trackId: '4', title: 'D', artist: 'x', score: -2),
          QueueTrack(id: 'e', trackId: '5', title: 'E', artist: 'x', score: 3),
        ];

        expect(rankQueue(queue).map((t) => t.id), ['b', 'e', 'a', 'c', 'd']);
        expect(rankQueue(const []), isEmpty);
      },
    );

    test('the second tap shows the vote taken back at once, before the backend answers', () async {
      final app = await started();
      await vote(app, second);
      final answer = Completer<ResponseBody>();
      app.backend.voteAnswer = (options) => answer.future;

      final pending = vote(app, second);
      await pumpEventQueue();

      expect(scores(app), [15, 12, 7]);
      expect(mine(app), [0, 0, 0]);
      answer.complete(
        jsonAnswer(
          '{"track_id": "$second", "new_score": 12, "my_vote": 0}',
          200,
        ),
      );
      await pending;
    });

    test('a vote switched from down to up adds 2 at once', () async {
      final backend = FakeAuthBackend()
        ..queues[_seedId] = [
          sampleQueueRow(id: 'a', title: 'A', score: 5),
          sampleQueueRow(id: 'b', title: 'B', score: 4, myVote: -1),
        ];
      final answer = Completer<ResponseBody>();
      final app = await started(backend: backend);
      backend.voteAnswer = (options) => answer.future;

      final pending = vote(app, 'b');
      await pumpEventQueue();

      expect(scores(app), [6, 5]);
      expect(mine(app), [1, 0]);
      expect(app.room(_seedId).value!.queue.first.id, 'b');
      answer.complete(
        jsonAnswer('{"track_id": "b", "new_score": 6, "my_vote": 1}', 200),
      );
      await pending;
    });

    test(
      'the room is dropped while the vote is on its way: nothing breaks',
      () async {
        final answer = Completer<ResponseBody>();
        final app = await _start();
        final subscription = app.watch(_seedId);
        await app.loaded(_seedId);
        app.backend.voteAnswer = (options) => answer.future;
        final pending = vote(app, second);
        await pumpEventQueue();

        subscription.close();
        await pumpEventQueue();
        answer.complete(
          jsonAnswer(
            '{"track_id": "$second", "new_score": 13, "my_vote": 1}',
            200,
          ),
        );

        expect(await pending, isNull);
      },
    );

    test(
      'a vote that is refused after a reload does not change the new queue',
      () async {
        final answer = Completer<ResponseBody>();
        final backend = FakeAuthBackend();
        final app = await started(backend: backend);
        backend.voteAnswer = (options) => answer.future;
        final pending = vote(app, second);
        await pumpEventQueue();
        backend.voteAnswer = null;
        backend.queues[_seedId] = [
          sampleQueueRow(id: second, title: 'One More Time', score: 20),
        ];
        await app.container.read(liveRoomProvider(_seedId).notifier).reload();

        answer.complete(jsonAnswer('{"error": "Nope."}', 403));
        final message = await pending;

        expect(message, isNull);
        expect(scores(app), [20]);
      },
    );

    test('the position is on its way and the room is loaded again: no vote is sent', () async {
      final backend = FakeAuthBackend()
        ..events = [sampleEvent(requiresGeoTimeLicense: true, radius: 300)];
      final position = Completer<GeoPoint>();
      final location = FakeLocationService(position);
      final app = await started(backend: backend, location: location);

      final pending = vote(app, second);
      await pumpEventQueue();
      await app.container.read(liveRoomProvider(_seedId).notifier).reload();
      position.complete(const GeoPoint(48.8966, 2.3184));
      final message = await pending;

      expect(message, isNull);
      expect(app.backend.votes, isEmpty);
    });

    test('rankQueue: songs that cannot be told apart keep their order, also in a long queue', () {
      final queue = [
        for (var i = 0; i < 60; i++)
          QueueTrack(
            id: 's$i',
            trackId: '$i',
            title: 'S$i',
            artist: 'x',
            score: 5,
            addedAt: DateTime.utc(2026, 10, 18, 10),
          ),
      ];

      expect(rankQueue(queue).map((t) => t.id).toList(), [
        for (var i = 0; i < 60; i++) 's$i',
      ]);
    });

    test(
      'rankQueue: for the same score the song that was added first goes first',
      () {
        QueueTrack at(String id, int score, String? time) => QueueTrack(
          id: id,
          trackId: id,
          title: id,
          artist: 'x',
          score: score,
          addedAt: time == null ? null : DateTime.parse(time),
        );
        final queue = [
          at('late', 5, '2026-10-18T12:00:00Z'),
          at('early', 5, '2026-10-18T09:00:00Z'),
          at('top', 6, '2026-10-18T18:00:00Z'),
        ];

        expect(rankQueue(queue).map((t) => t.id), ['top', 'early', 'late']);
      },
    );

    test(
      'rankQueue: a song with no time keeps its place among the same score',
      () {
        QueueTrack at(String id, String? time) => QueueTrack(
          id: id,
          trackId: id,
          title: id,
          artist: 'x',
          score: 5,
          addedAt: time == null ? null : DateTime.parse(time),
        );

        expect(
          rankQueue([at('a', null), at('b', '2026-10-18T09:00:00Z')])
              .map((t) => t.id),
          ['a', 'b'],
        );
        expect(
          rankQueue([at('b', '2026-10-18T09:00:00Z'), at('a', null)])
              .map((t) => t.id),
          ['b', 'a'],
        );
      },
    );
  });

  group('a queue from the socket, and the catch-up (4.16)', () {
    const first = 'ce69a2ce-b929-47f5-9fcd-471153bee40a';
    const second = '804baef8-ed1e-4836-a5bd-7f51afa55ecc';
    const third = 'e22ca825-aff9-4d9f-8457-e8a2df094e8a';

    Future<_App> started({FakeAuthBackend? backend}) async {
      final app = await _start(backend: backend);
      app.watch(_seedId);
      await app.loaded(_seedId);
      return app;
    }

    LiveRoomController notifier(_App app) =>
        app.container.read(liveRoomProvider(_seedId).notifier);
    List<String> ids(_App app) =>
        app.room(_seedId).value!.queue.map((t) => t.id).toList();
    List<int> scores(_App app) =>
        app.room(_seedId).value!.queue.map((t) => t.score).toList();
    List<int> mine(_App app) =>
        app.room(_seedId).value!.queue.map((t) => t.myVote).toList();

    /// A row of the queue, as the socket sends it (the same for everybody, so no vote).
    QueueTrack row(String id, int score, {int myVote = 0, String? at}) {
      return QueueTrack.fromAnswer(
        sampleQueueRow(
          id: id,
          title: 'Song $id'.substring(0, 12),
          score: score,
          myVote: myVote,
          addedAt: at ?? '2026-10-18T17:33:58Z',
        ),
      )!;
    }

    group('applyQueue', () {
      test('the new queue takes the place of the old one', () async {
        final app = await started();

        notifier(app).applyQueue([row(second, 20), row(first, 15)]);

        expect(ids(app), [second, first]);
        expect(scores(app), [20, 15]);
      });

      test('it is ranked: the highest score first', () async {
        final app = await started();

        notifier(app).applyQueue([row(first, 5), row(second, 9)]);

        expect(ids(app), [second, first]);
      });

      test('the event is kept', () async {
        final app = await started();

        notifier(app).applyQueue([row(first, 5)]);

        expect(app.room(_seedId).value!.event.title, '42 School Rooftop Party');
      });

      test('an empty queue empties the room', () async {
        final app = await started();

        notifier(app).applyQueue([]);

        expect(app.room(_seedId).value!.queue, isEmpty);
      });

      test(
        'what the user voted is kept: the socket says 0 for everybody',
        () async {
          final backend = FakeAuthBackend()
            ..queues[_seedId] = [
              sampleQueueRow(),
              sampleQueueRow(id: second, title: 'Two', score: 12, myVote: 1),
              sampleQueueRow(id: third, title: 'Three', score: 7, myVote: -1),
            ];
          final app = await started(backend: backend);
          expect(mine(app), [0, 1, -1]);

          notifier(app)
              .applyQueue([row(first, 16), row(second, 13), row(third, 6)]);

          expect(scores(app), [16, 13, 6]);
          expect(mine(app), [0, 1, -1]);
        },
      );

      test('a song that is new has no vote of the user', () async {
        final app = await started();

        notifier(app)
            .applyQueue([row(first, 15), row('brand-new-id', 3, myVote: 1)]);

        expect(ids(app), [first, 'brand-new-id']);
        expect(mine(app), [0, 0]);
      });

      test(
        'a song with a vote on its way stays as it is until the answer comes',
        () async {
          final answer = Completer<ResponseBody>();
          final backend = FakeAuthBackend()
            ..voteAnswer = (options) => answer.future;
          final app = await started(backend: backend);
          final pending = notifier(app).vote(second);
          await pumpEventQueue();
          expect(scores(app), [15, 13, 7]);

          // Somebody else voted for the first song; the second one shows 99 in the
          // queue of the socket, which has not seen the vote of this phone yet.
          notifier(app)
              .applyQueue([row(first, 16), row(second, 99), row(third, 7)]);

          expect(ids(app), [first, second, third]);
          expect(scores(app), [16, 13, 7]);
          expect(mine(app), [0, 1, 0]);
          answer.complete(
            jsonAnswer(
              '{"track_id": "$second", "new_score": 14, "my_vote": 1}',
              200,
            ),
          );
          expect(await pending, isNull);
          expect(scores(app), [16, 14, 7]);
          expect(mine(app), [0, 1, 0]);
        },
      );

      test('a song that is not on the screen is taken even while a vote of '
          'another song runs', () async {
        final answer = Completer<ResponseBody>();
        final backend = FakeAuthBackend()
          ..voteAnswer = (options) => answer.future;
        final app = await started(backend: backend);
        final pending = notifier(app).vote(second);
        await pumpEventQueue();

        notifier(app).applyQueue([row(first, 15), row('new-one', 1)]);

        expect(ids(app), [first, 'new-one']);
        answer.complete(
          jsonAnswer(
            '{"track_id": "$second", "new_score": 13, "my_vote": 1}',
            200,
          ),
        );
        await pending;
        // The song of the vote is not in the queue any more: the answer changes nothing.
        expect(ids(app), [first, 'new-one']);
      });

      test('it does nothing while the room is loading', () async {
        final app = await _start();
        app.watch(_seedId);
        expect(app.room(_seedId).isLoading, isTrue);

        notifier(app).applyQueue([row(first, 99)]);

        expect(app.room(_seedId).isLoading, isTrue);
        await app.loaded(_seedId);
        expect(scores(app), [15, 12, 7]);
      });
    });

    group('catchUp', () {
      test('it reads the queue again, with the votes of the user, and no '
          'spinner', () async {
        final app = await started();
        final states = <AsyncValue<LiveRoomState>>[];
        app.container.listen(
          liveRoomProvider(_seedId),
          (_, next) => states.add(next),
        );
        app.backend.queues[_seedId] = [
          sampleQueueRow(id: third, title: 'Three', score: 40, myVote: 1),
          sampleQueueRow(id: first, title: 'One', score: 15),
        ];

        await notifier(app).catchUp();

        expect(ids(app), [third, first]);
        expect(scores(app), [40, 15]);
        expect(mine(app), [1, 0]);
        expect(app.backend.queueCalls, 2);
        expect(states, isNotEmpty);
        expect(states.every((state) => !state.isLoading), isTrue);
        expect(
          app.backend.log.last,
          'GET events/$_seedId/queue/ Bearer access-1',
        );
      });

      test(
        'a song with a vote on its way stays as it is: the vote comes last',
        () async {
          final answer = Completer<ResponseBody>();
          final backend = FakeAuthBackend()
            ..voteAnswer = (options) => answer.future;
          final app = await started(backend: backend);
          final pending = notifier(app).vote(second);
          await pumpEventQueue();

          await notifier(app).catchUp();

          expect(scores(app), [15, 13, 7]);
          expect(mine(app), [0, 1, 0]);
          answer.complete(
            jsonAnswer(
              '{"track_id": "$second", "new_score": 13, "my_vote": 1}',
              200,
            ),
          );
          await pending;
        },
      );

      test('a problem is thrown, and the queue stays as it was', () async {
        final app = await started();
        app.backend.queueAnswer = (options) async => jsonAnswer('{}', 500);

        await expectLater(notifier(app).catchUp(), throwsA(isA<Object>()));

        expect(app.room(_seedId).hasValue, isTrue);
        expect(scores(app), [15, 12, 7]);
      });

      test('the server is off: the problem is thrown too', () async {
        final app = await started();
        app.backend.queueAnswer = (options) async {
          throw DioException.connectionError(
            requestOptions: options,
            reason: 'off',
          );
        };

        await expectLater(
          notifier(app).catchUp(),
          throwsA(
            isA<ApiException>().having(
              (e) => e.kind,
              'kind',
              ApiErrorKind.noNetwork,
            ),
          ),
        );

        expect(app.room(_seedId).hasValue, isTrue);
      });

      test('a 404 means the room is gone: the room is an error', () async {
        final app = await started();
        app.backend.queueAnswer = (options) async => jsonAnswer(
          '{"detail": "No EventRoom matches the given query."}',
          404,
        );

        await expectLater(
          notifier(app).catchUp(),
          throwsA(
            isA<ApiException>().having(
              (e) => e.kind,
              'kind',
              ApiErrorKind.notFound,
            ),
          ),
        );

        expect(app.room(_seedId).hasError, isTrue);
        expect(
          ApiException.from(app.room(_seedId).error!).kind,
          ApiErrorKind.notFound,
        );
      });

      test('an answer that comes after *Try again* is thrown away', () async {
        final app = await started();
        final held = Completer<ResponseBody>();
        var calls = 0;
        app.backend.queueAnswer = (options) {
          calls++;
          if (calls == 1) return held.future;
          return Future.value(jsonAnswer(jsonEncode(seedQueue()), 200));
        };
        final pending = notifier(app).catchUp();
        await pumpEventQueue();

        await notifier(app).reload();
        held.complete(
          jsonAnswer(jsonEncode([sampleQueueRow(id: third, score: 1)]), 200),
        );
        await pending;

        expect(ids(app), [first, second, third]);
        expect(scores(app), [15, 12, 7]);
      });

      test(
        'an answer that comes after the page was closed does nothing',
        () async {
          final app = await _start();
          final subscription = app.watch(_seedId);
          await app.loaded(_seedId);
          final held = Completer<ResponseBody>();
          app.backend.queueAnswer = (options) => held.future;
          final controller = notifier(app);
          final pending = controller.catchUp();
          await pumpEventQueue();

          subscription.close();
          await pumpEventQueue();
          held.complete(
            jsonAnswer(jsonEncode([sampleQueueRow(id: third, score: 1)]), 200),
          );

          await pending;
          expect(app.container.exists(liveRoomProvider(_seedId)), isFalse);
        },
      );

      test(
        'a 404 after the page was closed is not written in the room',
        () async {
          final app = await _start();
          final subscription = app.watch(_seedId);
          await app.loaded(_seedId);
          final held = Completer<ResponseBody>();
          app.backend.queueAnswer = (options) => held.future;
          final controller = notifier(app);
          final pending = controller.catchUp();
          await pumpEventQueue();

          subscription.close();
          await pumpEventQueue();
          held.complete(jsonAnswer('{"detail": "No EventRoom matches."}', 404));

          await expectLater(pending, throwsA(isA<ApiException>()));
        },
      );
    });
  });

  group('suggest (4.17)', () {
    const first = 'ce69a2ce-b929-47f5-9fcd-471153bee40a';
    const second = '804baef8-ed1e-4836-a5bd-7f51afa55ecc';
    const third = 'e22ca825-aff9-4d9f-8457-e8a2df094e8a';
    const fresh = Track(
      id: '5555',
      title: 'Digital Love',
      artist: 'Daft Punk',
      album: 'Discovery',
      artworkUrl: 'https://cdn-images.example.com/dl.jpg',
      durationSec: 301,
      previewUrl: 'https://cdnt-preview.example.com/dl.mp3',
    );

    Future<_App> started({FakeAuthBackend? backend}) async {
      final app = await _start(backend: backend);
      app.watch(_seedId);
      await app.loaded(_seedId);
      return app;
    }

    LiveRoomController notifier(_App app) =>
        app.container.read(liveRoomProvider(_seedId).notifier);
    List<String> titles(_App app) =>
        app.room(_seedId).value!.queue.map((t) => t.title).toList();
    List<int> scores(_App app) =>
        app.room(_seedId).value!.queue.map((t) => t.score).toList();

    test('a song is sent to the backend with the token, and joins the end of the queue with 0 votes', () async {
      final app = await started();

      final outcome = await notifier(app).suggest(fresh);

      expect(outcome, SuggestOutcome.added);
      expect(app.backend.suggestions.single, {
        'track_id': '5555',
        'title': 'Digital Love',
        'artist': 'Daft Punk',
        'album_art_url': 'https://cdn-images.example.com/dl.jpg',
        'preview_audio_url': 'https://cdnt-preview.example.com/dl.mp3',
        'duration_sec': 301,
        'event': _seedId,
      });
      expect(
        app.backend.log,
        contains('POST events/$_seedId/tracks/ Bearer access-1'),
      );
      expect(titles(app), [
        'Harder, Better, Faster, Stronger',
        'One More Time',
        'Around the World',
        'Digital Love',
      ]);
      expect(scores(app), [15, 12, 7, 0]);
      final added = app.room(_seedId).value!.queue.last;
      expect(added.trackId, '5555');
      expect(added.myVote, 0);
      expect(added.durationSec, 301);
    });

    test('the votes that are on the screen are not touched', () async {
      final backend = FakeAuthBackend()
        ..queues[_seedId] = [
          sampleQueueRow(),
          sampleQueueRow(id: second, title: 'Two', score: 12, myVote: 1),
          sampleQueueRow(id: third, title: 'Three', score: 7),
        ];
      final app = await started(backend: backend);

      await notifier(app).suggest(fresh);

      expect(app.room(_seedId).value!.queue.map((t) => t.myVote).toList(), [
        0,
        1,
        0,
        0,
      ]);
    });

    test('a song that is in the queue already gives alreadyQueued and changes nothing', () async {
      final app = await started();
      const known = Track(id: '657515', title: 'Around the World', artist: 'x');

      final outcome = await notifier(app).suggest(known);

      expect(outcome, SuggestOutcome.alreadyQueued);
      expect(app.backend.suggestions, hasLength(1));
      expect(scores(app), [15, 12, 7]);
      expect(app.room(_seedId).value!.queue.map((t) => t.id).toList(), [
        first,
        second,
        third,
      ]);
    });

    test(
      'another 400 (a field is missing) is thrown, not told as already queued',
      () async {
        final app = await started();

        await expectLater(
          notifier(app).suggest(const Track(id: '9', title: '', artist: 'x')),
          throwsA(
            isA<ApiException>()
                .having((e) => e.kind, 'kind', ApiErrorKind.invalid)
                .having(
                  (e) => e.fieldErrors.containsKey('title'),
                  'title',
                  true,
                ),
          ),
        );
        expect(scores(app), [15, 12, 7]);
      },
    );

    test(
      'a 403 and a server that is off are thrown with their sentence',
      () async {
        final app = await started();
        app.backend.suggestAnswer = (options) async => jsonAnswer(
          '{"error": "This event is private. You need an invitation."}',
          403,
        );

        await expectLater(
          notifier(app).suggest(fresh),
          throwsA(
            isA<ApiException>().having(
              (e) => e.message,
              'message',
              'This event is private. You need an invitation.',
            ),
          ),
        );

        app.backend.suggestAnswer = (options) async {
          throw DioException.connectionError(
            requestOptions: options,
            reason: 'off',
          );
        };
        await expectLater(
          notifier(app).suggest(fresh),
          throwsA(
            isA<ApiException>().having(
              (e) => e.kind,
              'kind',
              ApiErrorKind.noNetwork,
            ),
          ),
        );
        expect(scores(app), [15, 12, 7]);
      },
    );

    test(
      'a song that the socket brought first is not twice in the list',
      () async {
        final answer = Completer<ResponseBody>();
        final app = await started();
        app.backend.suggestAnswer = (options) => answer.future;
        final pending = notifier(app).suggest(fresh);
        await pumpEventQueue();

        // The socket tells the new row before the answer of the POST comes.
        final row = sampleQueueRow(
          id: 'row-new',
          trackId: '5555',
          title: 'Digital Love',
          score: 0,
          addedAt: '2026-10-25T20:00:00Z',
        );
        notifier(app).applyQueue([
          for (final r in seedQueue()) QueueTrack.fromAnswer(r)!,
          QueueTrack.fromAnswer(row)!,
        ]);
        answer.complete(jsonAnswer(jsonEncode(row), 201));

        expect(await pending, SuggestOutcome.added);
        expect(
          app.room(_seedId).value!.queue.where((t) => t.id == 'row-new'),
          hasLength(1),
        );
        expect(titles(app), hasLength(4));
      },
    );

    test(
      'an answer that comes after *Try again* is not put in the new list',
      () async {
        final answer = Completer<ResponseBody>();
        final app = await started();
        app.backend.suggestAnswer = (options) => answer.future;
        final pending = notifier(app).suggest(fresh);
        await pumpEventQueue();

        await notifier(app).reload();
        answer.complete(
          jsonAnswer(
            jsonEncode(sampleQueueRow(id: 'row-new', trackId: '5555')),
            201,
          ),
        );

        expect(await pending, SuggestOutcome.added);
        expect(titles(app), hasLength(3));
      },
    );

    test(
      'an answer that comes after the page was closed does nothing',
      () async {
        final answer = Completer<ResponseBody>();
        final app = await _start();
        final subscription = app.watch(_seedId);
        await app.loaded(_seedId);
        app.backend.suggestAnswer = (options) => answer.future;
        final controller = notifier(app);
        final pending = controller.suggest(fresh);
        await pumpEventQueue();

        subscription.close();
        await pumpEventQueue();
        answer.complete(
          jsonAnswer(
            jsonEncode(sampleQueueRow(id: 'row-new', trackId: '5555')),
            201,
          ),
        );

        expect(await pending, SuggestOutcome.added);
        expect(app.container.exists(liveRoomProvider(_seedId)), isFalse);
      },
    );

    test('while the room is loading nothing is put in the list', () async {
      final app = await _start();
      app.watch(_seedId);
      expect(app.room(_seedId).isLoading, isTrue);

      final outcome = await notifier(app).suggest(fresh);

      expect(outcome, SuggestOutcome.added);
      await app.loaded(_seedId);
      expect(app.room(_seedId).hasValue, isTrue);
    });
  });
}
