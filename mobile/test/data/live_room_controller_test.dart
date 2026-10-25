import 'dart:async';
import 'dart:convert';

import 'package:app/core/api/api_client.dart';
import 'package:app/core/api/api_exception.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:app/data/auth_controller.dart';
import 'package:app/data/auth_session.dart';
import 'package:app/data/live_room_controller.dart';
import 'package:app/data/token_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_backend.dart';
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
}
