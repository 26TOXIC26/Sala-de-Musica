import 'dart:async';
import 'dart:convert';

import 'package:app/core/api/api_client.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:app/data/auth_controller.dart';
import 'package:app/data/auth_session.dart';
import 'package:app/data/live_room_controller.dart';
import 'package:app/data/live_room_link.dart';
import 'package:app/data/token_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_backend.dart';
import '../helpers/fake_room_socket.dart';
import '../helpers/memory_token_store.dart';
import '../helpers/pump_app.dart';

import 'package:app/data/room_playback.dart';
import 'package:app/data/room_playback_controller.dart';

// The live link of a room (mini phase 4.16): it opens the socket of the room when the room
// is loaded, puts every `QUEUE_UPDATED` in the room, pings the server, and when the
// connection is lost it waits (1, 2, 4, 8, 16, 30 seconds), reads the queue again and
// connects again. The socket and the waiting are fakes that the test controls.

const _alice = AuthSession(accessToken: 'access-1', refreshToken: 'refresh-1');
const _seedId = '1e684429-2d40-4da5-8f23-37ad4b691cf7';
const _first = 'ce69a2ce-b929-47f5-9fcd-471153bee40a';
const _second = '804baef8-ed1e-4836-a5bd-7f51afa55ecc';
const _third = 'e22ca825-aff9-4d9f-8457-e8a2df094e8a';

const _ping = '{"action":"ping"}';

Duration _s(int seconds) => Duration(seconds: seconds);

/// What the server sends when the queue changes.
String _queueMessage(List<Map<String, Object?>> rows) =>
    jsonEncode({'type': 'QUEUE_UPDATED', 'queue': rows});

/// The same row as the socket sends it: nobody has a vote in it.
Map<String, Object?> _row(String id, int score, {String title = 'Song'}) =>
    sampleQueueRow(id: id, title: title, score: score);

class _Time {
  DateTime now = DateTime(2026, 10, 25, 20);
}

class _Link {
  _Link(this.container, this.backend, this.sockets, this.wait, this.time);

  final ProviderContainer container;
  final FakeAuthBackend backend;
  final FakeRoomSockets sockets;
  final FakeWait wait;
  final _Time time;

  /// Every change of the status, in order.
  final List<RoomLinkStatus> statuses = [];

  late ProviderSubscription<RoomLinkStatus> subscription;

  RoomLinkStatus get status => container.read(liveRoomLinkProvider(_seedId));
  AsyncValue<LiveRoomState> get room =>
      container.read(liveRoomProvider(_seedId));
  List<String> get ids => room.value!.queue.map((t) => t.id).toList();
  List<int> get scores => room.value!.queue.map((t) => t.score).toList();
  List<int> get mine => room.value!.queue.map((t) => t.myVote).toList();

  /// Starts the link, like a page that watches it.
  void watch() {
    subscription = container.listen(
      liveRoomLinkProvider(_seedId),
      (_, next) => statuses.add(next),
    );
  }

  /// Waits (in real time, a little) until [ok] is true.
  Future<void> until(bool Function() ok, [String? what]) async {
    final giveUp = DateTime.now().add(const Duration(seconds: 3));
    while (!ok() && DateTime.now().isBefore(giveUp)) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    await pumpEventQueue();
    expect(ok(), isTrue, reason: what);
  }

  /// Starts the link and waits for the first connection to be asked.
  Future<FakeRoomSocket> connecting() async {
    watch();
    await until(() => sockets.sockets.isNotEmpty, 'the first connection');
    return sockets.last;
  }

  /// Starts the link and opens the first connection: the link is live.
  Future<FakeRoomSocket> live() async {
    final socket = await connecting();
    socket.open();
    await until(() => status == RoomLinkStatus.live, 'live');
    return socket;
  }

  LiveRoomController get controller =>
      container.read(liveRoomProvider(_seedId).notifier);
}

Future<_Link> _start({FakeAuthBackend? backend}) async {
  final fake = backend ?? FakeAuthBackend();
  final sockets = FakeRoomSockets();
  final wait = FakeWait();
  final time = _Time();
  // The room of the backend is live and has no song to play yet, at the time of the tests (so the clock of
  // the server that the phone learns from it is the time of the tests).
  fake.playbacks.putIfAbsent(
    _seedId,
    () => playbackRow(serverTime: time.now.millisecondsSinceEpoch),
  );
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(
        await fakePreferences({serverAddressKey: 'http://192.168.1.20:8000'}),
      ),
      clientInfoProvider.overrideWithValue(fakeClientInfo),
      httpClientAdapterProvider.overrideWithValue(fake.adapter),
      tokenStoreProvider.overrideWithValue(MemoryTokenStore(_alice)),
      clockProvider.overrideWithValue(() => time.now),
      sockets.override,
      wait.override,
    ],
  );
  addTearDown(container.dispose);
  await container.read(authControllerProvider.future);
  return _Link(container, fake, sockets, wait, time);
}

void main() {
  group('the first connection', () {
    test('nothing is opened until the room is loaded', () async {
      final held = Completer<ResponseBody>();
      final backend = FakeAuthBackend()..roomAnswer = (options) => held.future;
      final link = await _start(backend: backend);

      link.watch();
      await pumpEventQueue();

      expect(link.room.isLoading, isTrue);
      expect(link.sockets.sockets, isEmpty);
      expect(link.status, RoomLinkStatus.connecting);
      held.complete(jsonAnswer(jsonEncode(link.backend.events.first), 200));
      await link.until(() => link.sockets.sockets.length == 1);
    });

    test(
      'it opens the socket of the room, with the token and the server address',
      () async {
        final link = await _start();

        final socket = await link.connecting();

        expect(
          socket.address.toString(),
          'ws://192.168.1.20:8000/ws/events/$_seedId/?token=access-1',
        );
        expect(link.sockets.sockets, hasLength(1));
      },
    );

    test(
      'the status is connecting until the server accepts, then live',
      () async {
        final link = await _start();

        final socket = await link.connecting();
        expect(link.status, RoomLinkStatus.connecting);
        socket.open();
        await link.until(() => link.status == RoomLinkStatus.live);

        expect(link.statuses, [RoomLinkStatus.live]);
      },
    );

    test(
      'a room that cannot be loaded has no socket until *Try again* works',
      () async {
        final backend = FakeAuthBackend()
          ..roomAnswer = (options) async => jsonAnswer(
            '{"detail": "No EventRoom matches the given query."}',
            404,
          );
        final link = await _start(backend: backend);

        link.watch();
        await link.until(() => link.room.hasError);
        await pumpEventQueue();

        expect(link.sockets.sockets, isEmpty);
        expect(link.status, RoomLinkStatus.connecting);

        backend.roomAnswer = null;
        await link.controller.reload();
        await link.until(() => link.sockets.sockets.length == 1);

        link.sockets.last.open();
        await link.until(() => link.status == RoomLinkStatus.live);
      },
    );

    test(
      'a link that starts when the room is already loaded connects at once',
      () async {
        final link = await _start();
        link.container.listen(liveRoomProvider(_seedId), (_, _) {});
        await link.until(() => link.room.hasValue);
        expect(link.sockets.sockets, isEmpty);

        link.watch();

        expect(link.sockets.sockets, hasLength(1));
      },
    );

    test('a room that is loaded again keeps its connection', () async {
      final link = await _start();
      await link.live();

      await link.controller.reload();
      await pumpEventQueue();

      expect(link.sockets.sockets, hasLength(1));
      expect(link.status, RoomLinkStatus.live);
    });

    test('a connection that does not open in 10 seconds is closed and counted lost', () async {
      final link = await _start();
      final socket = await link.connecting();
      expect(link.wait.waiting(_s(10)), 1);

      link.wait.finish(_s(10));
      await link.until(() => link.status == RoomLinkStatus.reconnecting);

      expect(socket.closed, isTrue);
      expect(link.wait.waiting(_s(1)), 1);
    });

    test(
      'a connection that opened is not hurt when its 10 seconds end',
      () async {
        final link = await _start();
        final socket = await link.live();

        link.wait.finish(_s(10));
        await pumpEventQueue();

        expect(link.status, RoomLinkStatus.live);
        expect(socket.closed, isFalse);
      },
    );

    test(
      'a connection that failed is not counted twice when its 10 seconds end',
      () async {
        final link = await _start();
        final socket = await link.connecting();

        socket.refuse();
        await link.until(() => link.status == RoomLinkStatus.reconnecting);
        link.wait.finish(_s(10));
        await pumpEventQueue();

        expect(link.statuses, [RoomLinkStatus.reconnecting]);
        expect(link.sockets.sockets, hasLength(1));
        expect(link.wait.waiting(_s(1)), 1);
      },
    );
  });

  group('the messages', () {
    test('a new queue changes the room: the order and the scores', () async {
      final link = await _start();
      final socket = await link.live();
      expect(link.ids, [_first, _second, _third]);

      socket.receive(
        _queueMessage([_row(_second, 20), _row(_first, 15), _row(_third, 7)]),
      );
      await link.until(() => link.ids.first == _second);

      expect(link.ids, [_second, _first, _third]);
      expect(link.scores, [20, 15, 7]);
    });

    test(
      'what the user voted is kept, the socket says 0 for everybody',
      () async {
        final backend = FakeAuthBackend()
          ..queues[_seedId] = [
            sampleQueueRow(),
            sampleQueueRow(id: _second, title: 'Two', score: 12, myVote: 1),
            sampleQueueRow(id: _third, title: 'Three', score: 7, myVote: -1),
          ];
        final link = await _start(backend: backend);
        final socket = await link.live();
        expect(link.mine, [0, 1, -1]);

        socket.receive(
          _queueMessage([_row(_first, 16), _row(_second, 13), _row(_third, 6)]),
        );
        await link.until(() => link.scores.first == 16);

        expect(link.scores, [16, 13, 6]);
        expect(link.mine, [0, 1, -1]);
      },
    );

    test('a song that somebody suggested joins the queue', () async {
      final link = await _start();
      final socket = await link.live();

      socket.receive(
        _queueMessage([
          _row(_first, 15),
          _row(_second, 12),
          _row(_third, 7),
          _row('new-song-id', 0, title: 'New'),
        ]),
      );
      await link.until(() => link.ids.length == 4);

      expect(link.ids.last, 'new-song-id');
    });

    test('a row with no id is left out', () async {
      final link = await _start();
      final socket = await link.live();

      socket.receive(
        _queueMessage([
          _row(_first, 15),
          {'title': 'no id', 'score': 99},
          _row(_second, 12),
        ]),
      );
      await link.until(() => link.ids.length == 2);

      expect(link.ids, [_first, _second]);
    });

    test('messages that are not a new queue change nothing', () async {
      final link = await _start();
      final socket = await link.live();

      for (final text in [
        '{"action": "pong"}',
        'this is not json',
        '[1, 2, 3]',
        '"QUEUE_UPDATED"',
        '{"type": "SOMETHING_ELSE", "queue": []}',
        '{"type": "QUEUE_UPDATED"}',
        '{"type": "QUEUE_UPDATED", "queue": "x"}',
        '{"queue": []}',
      ]) {
        socket.receive(text);
      }
      await pumpEventQueue();

      expect(link.scores, [15, 12, 7]);
      expect(link.status, RoomLinkStatus.live);
    });

    test('an empty queue empties the room', () async {
      final link = await _start();
      final socket = await link.live();

      socket.receive(_queueMessage([]));
      await link.until(() => link.room.value!.queue.isEmpty);
    });
  });

  group('the ping', () {
    test('a ping goes every 20 seconds', () async {
      final link = await _start();
      final socket = await link.live();
      expect(link.wait.waiting(_s(20)), 1);
      expect(socket.sent, isEmpty);

      link.wait.finish(_s(20));
      await pumpEventQueue();
      expect(socket.sent, [_ping]);

      expect(link.wait.waiting(_s(20)), 1);
      link.wait.finish(_s(20));
      await pumpEventQueue();
      expect(socket.sent, [_ping, _ping]);
    });

    test('a connection that says nothing for 50 seconds is trusted, for more it is lost', () async {
      final link = await _start();
      final socket = await link.live();
      final start = link.time.now;

      link.time.now = start.add(_s(50));
      link.wait.finish(_s(20));
      await pumpEventQueue();
      expect(socket.closed, isFalse);
      expect(link.status, RoomLinkStatus.live);

      link.time.now = start.add(_s(50) + const Duration(milliseconds: 1));
      link.wait.finish(_s(20));
      await link.until(() => link.status == RoomLinkStatus.reconnecting);

      expect(socket.closed, isTrue);
      expect(link.wait.waiting(_s(1)), 1);
    });

    test(
      'every message of the server, a pong too, starts the 50 seconds again',
      () async {
        final link = await _start();
        final socket = await link.live();
        final start = link.time.now;

        link.time.now = start.add(_s(40));
        socket.receive('{"action": "pong"}');
        await pumpEventQueue();
        link.time.now = start.add(_s(90));
        link.wait.finish(_s(20));
        await pumpEventQueue();

        expect(socket.closed, isFalse);
        expect(socket.sent, [_ping]);
        expect(link.status, RoomLinkStatus.live);
      },
    );

    test(
      'a ping on a connection that is closing does not break the link',
      () async {
        final link = await _start();
        final socket = await link.live();

        socket.closed = true;
        link.wait.finish(_s(20));
        await pumpEventQueue();

        expect(link.status, RoomLinkStatus.live);
      },
    );

    test('the ping of an old connection does not go to the new one', () async {
      final link = await _start();
      final old = await link.live();
      old.lose();
      await link.until(() => link.status == RoomLinkStatus.reconnecting);
      link.wait.finish(_s(1));
      await link.until(() => link.sockets.sockets.length == 2);
      final fresh = link.sockets.last;
      fresh.open();
      await link.until(() => link.status == RoomLinkStatus.live);

      // The first connection asked for its 20 seconds; they end now.
      expect(link.wait.waiting(_s(20)), 2);
      link.wait.finish(_s(20));
      await pumpEventQueue();

      expect(old.sent, isEmpty);
      expect(fresh.sent, isEmpty);
    });
  });

  group('a connection that is lost', () {
    test('the server closes it: reconnecting, 1 second, the queue again, a new connection', () async {
      final link = await _start();
      final socket = await link.live();
      expect(link.backend.queueCalls, 1);

      socket.lose();
      await link.until(() => link.status == RoomLinkStatus.reconnecting);

      expect(socket.closed, isTrue);
      expect(link.wait.waiting(_s(1)), 1);
      expect(link.sockets.sockets, hasLength(1));

      link.wait.finish(_s(1));
      await link.until(() => link.sockets.sockets.length == 2);

      expect(link.backend.queueCalls, 2);
      expect(link.sockets.last.address, socket.address);
      expect(link.status, RoomLinkStatus.reconnecting);
      link.sockets.last.open();
      await link.until(() => link.status == RoomLinkStatus.live);
      expect(link.statuses, [
        RoomLinkStatus.live,
        RoomLinkStatus.reconnecting,
        RoomLinkStatus.live,
      ]);
    });

    test('it breaks with a problem: the same', () async {
      final link = await _start();
      final socket = await link.live();

      socket.breakWith('the network went away');
      await link.until(() => link.status == RoomLinkStatus.reconnecting);

      expect(socket.closed, isTrue);
      expect(link.wait.waiting(_s(1)), 1);
    });

    test(
      'what happened while it was lost comes with the queue that is read again',
      () async {
        final link = await _start();
        final socket = await link.live();
        link.backend.queues[_seedId] = [
          sampleQueueRow(id: _second, title: 'Two', score: 30, myVote: 1),
          sampleQueueRow(),
        ];

        socket.lose();
        await link.until(() => link.status == RoomLinkStatus.reconnecting);
        link.wait.finish(_s(1));
        await link.until(() => link.sockets.sockets.length == 2);

        expect(link.ids, [_second, _first]);
        expect(link.scores, [30, 15]);
        expect(link.mine, [1, 0]);
      },
    );

    test('the room does not show a spinner while it reconnects', () async {
      final link = await _start();
      final socket = await link.live();
      final loading = <bool>[];
      link.container.listen(
        liveRoomProvider(_seedId),
        (_, next) => loading.add(next.isLoading),
      );

      socket.lose();
      await link.until(() => link.status == RoomLinkStatus.reconnecting);
      link.wait.finish(_s(1));
      await link.until(() => link.sockets.sockets.length == 2);

      expect(loading.where((l) => l), isEmpty);
    });

    test('the waits grow: 1, 2, 4, 8, 16, 30, 30 seconds', () async {
      final link = await _start();
      await link.connecting();

      for (var i = 0; i < 7; i++) {
        final seconds = const [1, 2, 4, 8, 16, 30, 30][i];
        link.sockets.last.refuse();
        await link.until(
          () => link.wait.waiting(_s(seconds)) == 1,
          'the wait of $seconds seconds',
        );
        expect(link.status, RoomLinkStatus.reconnecting);
        link.wait.finish(_s(seconds));
        await link.until(() => link.sockets.sockets.length == i + 2);
      }
      expect(link.backend.queueCalls, 8);
    });

    test(
      'after a connection that worked, the wait starts again at 1 second',
      () async {
        final link = await _start();
        final first = await link.connecting();
        first.refuse();
        await link.until(() => link.wait.waiting(_s(1)) == 1);
        link.wait.finish(_s(1));
        await link.until(() => link.sockets.sockets.length == 2);
        link.sockets.last.refuse();
        await link.until(() => link.wait.waiting(_s(2)) == 1);
        link.wait.finish(_s(2));
        await link.until(() => link.sockets.sockets.length == 3);

        link.sockets.last.open();
        await link.until(() => link.status == RoomLinkStatus.live);
        link.sockets.last.lose();
        await link.until(() => link.status == RoomLinkStatus.reconnecting);

        expect(link.wait.waiting(_s(1)), 1);
        expect(link.wait.waiting(_s(4)), 0);
      },
    );

    test(
      'the first connection is not asked for the queue: it was just loaded',
      () async {
        final link = await _start();
        await link.connecting();

        expect(link.backend.queueCalls, 1);
      },
    );

    test('a queue that cannot be read waits longer and tries again', () async {
      final link = await _start();
      final socket = await link.live();
      link.backend.queueAnswer = (options) async => jsonAnswer('{}', 500);

      socket.lose();
      await link.until(() => link.status == RoomLinkStatus.reconnecting);
      link.wait.finish(_s(1));
      await link.until(() => link.wait.waiting(_s(2)) == 1);

      expect(link.sockets.sockets, hasLength(1));
      expect(link.status, RoomLinkStatus.reconnecting);
      expect(link.room.hasValue, isTrue);

      link.backend.queueAnswer = null;
      link.wait.finish(_s(2));
      await link.until(() => link.sockets.sockets.length == 2);
    });

    test('the new connection uses the token that the user has then', () async {
      final link = await _start();
      final socket = await link.live();
      socket.lose();
      await link.until(() => link.status == RoomLinkStatus.reconnecting);
      link.backend.validAccess = 'access-2';
      await link.container
          .read(authControllerProvider.notifier)
          .signIn(
            const AuthSession(
              accessToken: 'access-2',
              refreshToken: 'refresh-2',
            ),
          );

      link.wait.finish(_s(1));
      await link.until(() => link.sockets.sockets.length == 2);

      expect(link.sockets.last.address.queryParameters, {'token': 'access-2'});
    });

    test('the room is gone (404 when the queue is read): no more tries, the room is an error', () async {
      final link = await _start();
      final socket = await link.live();
      link.backend.queueAnswer = (options) async => jsonAnswer(
        '{"detail": "No EventRoom matches the given query."}',
        404,
      );

      socket.lose();
      await link.until(() => link.status == RoomLinkStatus.reconnecting);
      link.wait.finish(_s(1));
      await link.until(() => link.room.hasError);
      await pumpEventQueue();

      expect(link.sockets.sockets, hasLength(1));
      expect(link.status, RoomLinkStatus.connecting);
      expect(link.wait.waiting(_s(2)), 0);

      // *Try again* works: the link starts again.
      link.backend.queueAnswer = null;
      await link.controller.reload();
      await link.until(() => link.sockets.sockets.length == 2);
      link.sockets.last.open();
      await link.until(() => link.status == RoomLinkStatus.live);
    });
  });

  group('the end of the link', () {
    test('when the page is closed the connection is closed', () async {
      final link = await _start();
      final socket = await link.live();

      link.subscription.close();
      await pumpEventQueue();

      expect(socket.closed, isTrue);
    });

    test('a link that is closed while it waits does not try again', () async {
      final link = await _start();
      final socket = await link.live();
      socket.lose();
      await link.until(() => link.status == RoomLinkStatus.reconnecting);
      final calls = link.backend.queueCalls;

      link.subscription.close();
      await pumpEventQueue();
      link.wait.finish(_s(1));
      await pumpEventQueue();

      expect(link.sockets.sockets, hasLength(1));
      expect(link.backend.queueCalls, calls);
    });

    test('a link that is closed while a connection opens closes it', () async {
      final link = await _start();
      final socket = await link.connecting();

      link.subscription.close();
      await pumpEventQueue();
      socket.open();
      await pumpEventQueue();

      expect(socket.closed, isTrue);
    });

    test('when the user logs out the connection is closed and nothing is opened again', () async {
      final link = await _start();
      final socket = await link.live();

      await link.container.read(authControllerProvider.notifier).signOut();
      await pumpEventQueue();

      expect(socket.closed, isTrue);
      expect(link.sockets.sockets, hasLength(1));
    });

    test('a ping that comes after the link was closed does nothing', () async {
      final link = await _start();
      final socket = await link.live();
      link.subscription.close();
      await pumpEventQueue();

      link.wait.finish(_s(20));
      await pumpEventQueue();

      expect(socket.sent, isEmpty);
    });
  });

  group('reconnectDelay', () {
    test('1, 2, 4, 8, 16 and then 30 seconds', () {
      expect(
        [for (var i = 0; i < 8; i++) reconnectDelay(i).inSeconds],
        [1, 2, 4, 8, 16, 30, 30, 30],
      );
    });

    test('a number under 0 is the first wait, a very big one is the last', () {
      expect(reconnectDelay(-3), _s(1));
      expect(reconnectDelay(100000), _s(30));
    });
  });

  group('the clock of the room (2026-11-18)', () {
    const start = 1795132800000; // 2026-11-20 00:00:00 UTC

    String message({
      String status = 'LIVE',
      Map<String, Object?>? track,
      int serverTime = start + 12000,
      int startedAt = start,
    }) => jsonEncode(
      playbackRow(
        status: status,
        track: track,
        serverTime: serverTime,
        startedAt: startedAt,
      ),
    );

    test(
      'a PLAYBACK message tells what plays now: the song and since when',
      () async {
        final link = await _start();
        // A page of the room watches the clock (and the sync with it): it stays alive.
        link.container.listen(roomPlaybackProvider(_seedId), (_, _) {});
        final socket = await link.live();

        socket.receive(message(track: _row(_first, 5, title: 'The song')));
        await link.until(
          () =>
              link.container.read(roomPlaybackProvider(_seedId))?.track != null,
          'the song of the clock',
        );

        final clock = link.container.read(roomPlaybackProvider(_seedId));
        expect(clock!.status, RoomStatus.live);
        expect(clock.track!.title, 'The song');
        expect(clock.startedAtMs, start);
        expect(clock.positionMs, 12000);
      },
    );

    test('the next PLAYBACK message replaces it', () async {
      final link = await _start();
      // A page of the room watches the clock (and the sync with it): it stays alive.
      link.container.listen(roomPlaybackProvider(_seedId), (_, _) {});
      final socket = await link.live();
      socket.receive(message(track: _row(_first, 5, title: 'One')));
      await pumpEventQueue();

      socket.receive(
        message(
          track: _row(_second, 3, title: 'Two'),
          serverTime: start + 30000,
          startedAt: start + 30000,
        ),
      );
      await pumpEventQueue();

      final clock = link.container.read(roomPlaybackProvider(_seedId));
      expect(clock!.track!.title, 'Two');
      expect(clock.startedAtMs, start + 30000);
    });

    test('a room that did not start, or that is over, is told too', () async {
      final link = await _start();
      // A page of the room watches the clock (and the sync with it): it stays alive.
      link.container.listen(roomPlaybackProvider(_seedId), (_, _) {});
      final socket = await link.live();

      socket.receive(message(status: 'ENDED', serverTime: start + 99000));
      await pumpEventQueue();

      final clock = link.container.read(roomPlaybackProvider(_seedId));
      expect(clock!.status, RoomStatus.ended);
      expect(clock.isPlaying, isFalse);
    });

    test(
      'a PLAYBACK message teaches the phone the clock of the server',
      () async {
        final link = await _start();
        final socket = await link.live();
        final phone = link.time.now.millisecondsSinceEpoch;

        socket.receive(message(serverTime: phone + 2500));
        await pumpEventQueue();

        expect(link.container.read(serverClockProvider).differenceMs, 2500);
      },
    );

    test('the pong teaches it too', () async {
      final link = await _start();
      // A page of the room watches the clock (and the sync with it): it stays alive.
      link.container.listen(roomPlaybackProvider(_seedId), (_, _) {});
      final socket = await link.live();
      final phone = link.time.now.millisecondsSinceEpoch;

      socket.receive(
        jsonEncode({'action': 'pong', 'server_time': phone + 900}),
      );
      await pumpEventQueue();

      expect(link.container.read(serverClockProvider).differenceMs, 900);
    });

    test('a pong with no time, a PLAYBACK that is not one and an unknown message change nothing', () async {
      final link = await _start();
      // A page of the room watches the clock (and the sync with it): it stays alive.
      link.container.listen(roomPlaybackProvider(_seedId), (_, _) {});
      final socket = await link.live();
      await pumpEventQueue();
      final before = link.container.read(roomPlaybackProvider(_seedId));

      socket.receive('{"action":"pong"}');
      socket.receive('{"action":"pong","server_time":"later"}');
      socket.receive('{"type":"PLAYBACK","status":"SOMETHING"}');
      socket.receive('{"type":"PLAYBACK"}');
      socket.receive('{"type":"SOMETHING_NEW"}');
      socket.receive('not json');
      await pumpEventQueue();

      expect(link.container.read(roomPlaybackProvider(_seedId)), before);
      expect(link.status, RoomLinkStatus.live);
    });

    test('a message about the queue still changes the queue', () async {
      final link = await _start();
      // A page of the room watches the clock (and the sync with it): it stays alive.
      link.container.listen(roomPlaybackProvider(_seedId), (_, _) {});
      final socket = await link.live();

      socket.receive(_queueMessage([_row(_first, 9), _row(_second, 1)]));
      await pumpEventQueue();

      expect(link.ids, [_first, _second]);
      expect(link.scores, [9, 1]);
    });
  });
}
