import 'package:app/core/clock/clock.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:app/core/offline/live_connection.dart';
import 'package:app/core/offline/server_reachability.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_connection.dart';
import '../../helpers/fake_room_socket.dart';
import '../../helpers/pump_app.dart';

// The live connection of the app (bonus VI.4, *Offline Mode*): a WebSocket that is kept open, with a
// ping every few seconds, so the app knows at once when the server is gone and when it is back.

const _ping = '{"action":"ping"}';
const _pong = '{"action":"pong"}';
const _six = Duration(seconds: 6);

class _World {
  _World(this.container, this.sockets, this.wait, this.server);

  final ProviderContainer container;
  final FakeRoomSockets sockets;
  final FakeWait wait;

  /// The server, as the question *are you there?* finds it: there by default.
  final FakeHealthServer server;

  bool get offline => container.read(serverReachabilityProvider).offline;

  /// Nobody answers any more (the server went away, or the network).
  void serverAway() => server.there = false;

  /// The server answers again.
  void serverBack() => server.there = true;

  /// Every change of the strip's news that the app got from now on (`true`: online).
  List<bool> listenToChanges() {
    final heard = <bool>[];
    container.listen(
      serverReachabilityProvider,
      (_, next) => heard.add(next.online),
    );
    return heard;
  }

  /// Starts the live connection, as the strip at the edge of the app does.
  LiveConnection start() => container.read(liveConnectionProvider);

  /// Lets what the fakes started come through.
  Future<void> settle() async {
    for (var i = 0; i < 4; i++) {
      await pumpEventQueue();
    }
  }
}

Future<_World> _start({String address = 'http://example.test:9000'}) async {
  final sockets = FakeRoomSockets();
  final wait = FakeWait();
  final server = FakeHealthServer();
  // A clock that ticks at every look, so *after the ping* is a real moment.
  var tick = 0;
  final base = DateTime.utc(2026, 11, 17, 10);
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(
        await fakePreferences({'server_address': address}),
      ),
      sockets.override,
      wait.override,
      ...server.overrides,
      clockProvider.overrideWithValue(
        () => base.add(Duration(microseconds: tick++)),
      ),
    ],
  );
  addTearDown(container.dispose);
  return _World(container, sockets, wait, server);
}

void main() {
  group('the address', () {
    test('is the socket ws/live/ of the server, with no token', () async {
      final world = await _start();

      world.start();

      expect(
        world.sockets.last.address.toString(),
        'ws://example.test:9000/ws/live/',
      );
      expect(world.sockets.last.address.queryParameters, isEmpty);
    });

    test('is a secure socket for a secure server', () async {
      final world = await _start(address: 'https://music.example.test');

      world.start();

      expect(
        world.sockets.last.address.toString(),
        'wss://music.example.test/ws/live/',
      );
    });
  });

  group('when the socket opens', () {
    test(
      'the server is there: the app is online, and the first ping goes at once',
      () async {
        final world = await _start();
        world.container
            .read(serverReachabilityProvider.notifier)
            .reportNoAnswer();
        expect(world.offline, isTrue);

        world.start();
        world.sockets.last.open();
        await world.settle();

        expect(world.offline, isFalse);
        expect(world.sockets.last.sent, [_ping]);
      },
    );

    test(
      'a pong in time keeps it, and the next ping goes after four seconds',
      () async {
        final world = await _start();
        world.start();
        world.sockets.last.open();
        await world.settle();
        world.sockets.last.receive(_pong);
        await world.settle();

        // The three seconds for the pong end: it came, so nothing happens. Then one more second (four
        // in all since the ping) and the next ping goes.
        world.wait.finish(LiveConnection.pongWithin);
        await world.settle();
        expect(world.sockets.last.closed, isFalse);
        expect(world.sockets.last.sent, [_ping]);
        world.wait.finish(const Duration(seconds: 1));
        await world.settle();

        expect(world.sockets.last.sent, [_ping, _ping]);
        expect(world.offline, isFalse);
      },
    );
  });

  group('when the server does not answer a ping', () {
    test('and the server is away: the connection is closed and the app is offline within three seconds', () async {
      final world = await _start();
      world.start();
      world.sockets.last.open();
      await world.settle();
      expect(world.offline, isFalse);

      // The server goes away without a word, and the three seconds go by with no pong.
      world.serverAway();
      world.wait.finish(LiveConnection.pongWithin);
      await world.settle();

      expect(world.sockets.sockets.first.closed, isTrue);
      expect(world.offline, isTrue);
    });

    test('and the server is there (a tab that slept, a slow moment): the app stays online', () async {
      final world = await _start();
      world.start();
      world.sockets.last.open();
      await world.settle();
      final heard = world.listenToChanges();

      world.wait.finish(LiveConnection.pongWithin);
      await world.settle();

      // The connection was closed, but the one question found the server: nothing is said.
      expect(world.sockets.sockets.first.closed, isTrue);
      expect(world.server.asked, ['GET health/']);
      expect(world.offline, isFalse);
      expect(heard, isEmpty);
      // The socket is tried again soon.
      expect(world.wait.waiting(const Duration(seconds: 1)), 1);
    });

    test('it tries again after a second, and finds the server back', () async {
      final world = await _start();
      world.start();
      world.sockets.last.open();
      await world.settle();
      world.serverAway();
      world.wait.finish(LiveConnection.pongWithin);
      await world.settle();
      expect(world.offline, isTrue);
      expect(world.sockets.sockets, hasLength(1));

      world.serverBack();
      world.wait.finish(const Duration(seconds: 1));
      await world.settle();
      expect(world.sockets.sockets, hasLength(2));
      world.sockets.last.open();
      await world.settle();

      expect(world.offline, isFalse);
    });
  });

  group('when the connection is lost', () {
    test('the server closes the socket and is away: offline at once, and a new try after a second', () async {
      final world = await _start();
      world.start();
      world.sockets.last.open();
      await world.settle();
      expect(world.offline, isFalse);

      world.serverAway();
      world.sockets.last.lose();
      await world.settle();

      expect(world.offline, isTrue);
      expect(world.wait.waiting(const Duration(seconds: 1)), 1);
    });

    test('the socket breaks with a problem and the server is away: offline at once', () async {
      final world = await _start();
      world.start();
      world.sockets.last.open();
      await world.settle();

      world.serverAway();
      world.sockets.last.breakWith('connection reset');
      await world.settle();

      expect(world.offline, isTrue);
    });

    test('the tries come every 1, 2, then 3 seconds, as long as the server is away', () async {
      final world = await _start();
      world.serverAway();
      world.start();
      world.sockets.last.refuse();
      await world.settle();
      expect(world.offline, isTrue);

      final delays = <Duration>[];
      for (var i = 0; i < 5; i++) {
        final delay = world.wait.asked.last;
        delays.add(delay);
        world.wait.finish(delay);
        await world.settle();
        world.sockets.last.refuse();
        await world.settle();
      }

      expect(delays, [
        const Duration(seconds: 1),
        const Duration(seconds: 2),
        const Duration(seconds: 3),
        const Duration(seconds: 3),
        const Duration(seconds: 3),
      ]);
      expect(world.sockets.sockets, hasLength(6));
    });

    test(
      'a socket that never opens counts as lost after six seconds',
      () async {
        final world = await _start();
        world.start();
        await world.settle();
        expect(world.offline, isFalse, reason: 'nothing is known yet');

        world.serverAway();
        world.wait.finish(_six);
        await world.settle();

        expect(world.offline, isTrue);
      },
    );

    test('after a lost connection the first socket that opens brings the app back online', () async {
      final world = await _start();
      world.serverAway();
      world.start();
      world.sockets.last.open();
      await world.settle();
      world.sockets.last.lose();
      await world.settle();
      expect(world.offline, isTrue);

      // The server stays away for one more try (1 s, then 2 s), and then it is back.
      world.wait.finish(const Duration(seconds: 1));
      await world.settle();
      world.sockets.last.refuse();
      await world.settle();
      world.serverBack();
      world.wait.finish(const Duration(seconds: 2));
      await world.settle();
      world.sockets.last.open();
      await world.settle();

      expect(world.offline, isFalse);
      // The count of the tries starts again: the next loss waits one second, not three.
      world.sockets.last.lose();
      await world.settle();
      expect(world.wait.waiting(const Duration(seconds: 1)), 1);
    });
  });

  group('a server that answers but whose socket does not work', () {
    // What the package says when the answer to the call was not the one of a socket (a proxy, an
    // older backend without ws/live/, a browser that refuses it).
    const notUpgraded =
        "WebSocketChannelException: WebSocketException: Connection to "
        "'http://example.test:9000/ws/live/' was not upgraded to websocket";

    test('is still there: the app stays online, and tries the socket less and less often', () async {
      final world = await _start();
      final heard = world.listenToChanges();
      world.start();

      final delays = <Duration>[];
      for (var i = 0; i < 8; i++) {
        world.sockets.last.refuse(notUpgraded);
        await world.settle();
        final delay = world.wait.asked.last;
        delays.add(delay);
        world.wait.finish(delay);
        await world.settle();
      }

      expect(delays, [
        const Duration(seconds: 1),
        const Duration(seconds: 2),
        const Duration(seconds: 4),
        const Duration(seconds: 8),
        const Duration(seconds: 16),
        const Duration(seconds: 30),
        const Duration(seconds: 30),
        const Duration(seconds: 30),
      ]);
      expect(world.offline, isFalse);
      expect(heard, isEmpty, reason: 'the strip never moved');
    });

    test('is asked one question for each failure, and no more', () async {
      final world = await _start();
      world.start();

      world.sockets.last.refuse(notUpgraded);
      await world.settle();
      expect(world.server.asked, ['GET health/']);

      world.wait.finish(const Duration(seconds: 1));
      await world.settle();
      world.sockets.last.refuse(notUpgraded);
      await world.settle();
      expect(world.server.asked, hasLength(2));
    });

    test('whatever the socket does, the strip does not flash (many failures of every kind)', () async {
      final world = await _start();
      final heard = world.listenToChanges();
      world.start();

      // Forty failures of three kinds: refused, closed after it opened, broken after it opened.
      for (var i = 0; i < 40; i++) {
        switch (i % 4) {
          case 0:
            world.sockets.last.refuse(notUpgraded);
          case 1:
            world.sockets.last.refuse('SocketException: Connection refused');
          case 2:
            world.sockets.last.open();
            await world.settle();
            world.sockets.last.lose();
          case 3:
            world.sockets.last.open();
            await world.settle();
            world.sockets.last.breakWith('connection reset');
        }
        await world.settle();
        final delay = world.wait.asked.last;
        if (world.wait.waiting(delay) > 0) world.wait.finish(delay);
        await world.settle();
      }

      expect(world.offline, isFalse);
      expect(
        heard,
        isEmpty,
        reason: 'a server that answers never turns the strip red',
      );
    });

    test(
      'a real refusal (nobody answers the question either) is offline',
      () async {
        final world = await _start();
        world.serverAway();
        world.start();

        world.sockets.last.refuse('SocketException: Connection refused');
        await world.settle();

        expect(world.offline, isTrue);
      },
    );

    test(
      'an older backend (404 for health/) is a backend that is there',
      () async {
        final world = await _start();
        world.server.status = 404;
        world.start();

        world.sockets.last.refuse(notUpgraded);
        await world.settle();

        expect(world.offline, isFalse);
      },
    );
  });

  group('a device with no network', () {
    test('the app is offline already: nobody is asked, and the socket is tried again soon', () async {
      final world = await _start();
      world.start();
      world.sockets.last.open();
      await world.settle();
      world.container
          .read(serverReachabilityProvider.notifier)
          .setDeviceOnline(false);

      world.sockets.last.lose();
      await world.settle();

      expect(world.server.asked, isEmpty);
      expect(world.server.missed, 0);
      expect(world.offline, isTrue);
      expect(world.wait.waiting(const Duration(seconds: 1)), 1);
    });

    test(
      'a socket that opens does not make the app online: the device decides',
      () async {
        final world = await _start();
        world.container
            .read(serverReachabilityProvider.notifier)
            .setDeviceOnline(false);

        // A server on the same computer still answers with the WiFi off.
        world.start();
        world.sockets.last.open();
        await world.settle();
        expect(world.offline, isTrue);

        world.container
            .read(serverReachabilityProvider.notifier)
            .setDeviceOnline(true);
        expect(world.offline, isFalse);
      },
    );
  });

  group('stopping', () {
    test('closes the socket and does not try again', () async {
      final world = await _start();
      final link = world.start();
      world.sockets.last.open();
      await world.settle();

      link.stop();
      await world.settle();
      expect(world.sockets.last.closed, isTrue);
      // The pings and the tries end: nothing that waited makes a new socket.
      for (final time in [
        LiveConnection.pongWithin,
        const Duration(seconds: 1),
      ]) {
        if (world.wait.waiting(time) > 0) world.wait.finish(time);
      }
      await world.settle();

      expect(world.sockets.sockets, hasLength(1));
      expect(world.offline, isFalse);
    });

    test('is what happens when the container is gone', () async {
      final world = await _start();
      world.start();
      world.sockets.last.open();
      await world.settle();

      world.container.dispose();
      await world.settle();

      expect(world.sockets.last.closed, isTrue);
    });
  });

  test('another server address makes a new connection to it', () async {
    final world = await _start();
    world.start();
    world.sockets.last.open();
    await world.settle();
    final first = world.sockets.last;

    await world.container
        .read(serverAddressProvider.notifier)
        .save('http://other.test:8000');
    world.start();
    await world.settle();

    expect(first.closed, isTrue);
    expect(world.sockets.sockets, hasLength(2));
    expect(
      world.sockets.last.address.toString(),
      'ws://other.test:8000/ws/live/',
    );
  });
}
