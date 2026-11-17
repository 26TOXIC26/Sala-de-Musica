import 'dart:async';

import 'package:app/core/config/server_address_provider.dart';
import 'package:app/core/offline/connection_checker.dart';
import 'package:app/core/offline/server_reachability.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_connection.dart';
import '../../helpers/pump_app.dart';

// The question that settles a doubt (bonus VI.4, *Offline Mode*): one `GET /api/health/`, and only a
// question with no answer puts the app offline.

class _World {
  _World(this.container, this.server);

  final ProviderContainer container;
  final FakeHealthServer server;

  ConnectionChecker get checker => container.read(connectionCheckerProvider);

  Reachability get state => container.read(serverReachabilityProvider);

  ServerReachability get reachability =>
      container.read(serverReachabilityProvider.notifier);
}

Future<_World> _start({bool announce = true}) async {
  final server = FakeHealthServer();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(
        await fakePreferences({'server_address': 'http://example.test:9000'}),
      ),
      announceConnectionProvider.overrideWithValue(announce),
      ...server.overrides,
    ],
  );
  addTearDown(container.dispose);
  return _World(container, server);
}

void main() {
  group('check', () {
    test('asks GET /api/health/ of the saved server, and a server that answers is there', () async {
      final world = await _start();

      final there = await world.checker.check();

      expect(there, isTrue);
      expect(world.server.asked, ['GET health/']);
      expect(
        world.server.uris.single.toString(),
        'http://example.test:9000/api/health/',
      );
      expect(world.state.online, isTrue);
    });

    test('an older backend that says 404 is a backend that is there', () async {
      final world = await _start();
      world.server.status = 404;

      expect(await world.checker.check(), isTrue);
      expect(world.state.online, isTrue);
    });

    test('a server that says 500 is there too (it answers)', () async {
      final world = await _start();
      world.server.status = 500;

      expect(await world.checker.check(), isTrue);
      expect(world.state.online, isTrue);
    });

    test('a server that does not answer puts the app offline', () async {
      final world = await _start();
      world.server.there = false;

      final there = await world.checker.check();

      expect(there, isFalse);
      expect(world.state.offline, isTrue);
      expect(world.state.serverUp, isFalse);
    });

    test('the first answer after that puts it back online', () async {
      final world = await _start();
      world.server.there = false;
      await world.checker.check();
      expect(world.state.offline, isTrue);

      world.server.there = true;
      await world.checker.check();

      expect(world.state.online, isTrue);
    });

    test('questions that are asked together are one question', () async {
      final world = await _start();
      final hold = Completer<void>();
      world.server.holdAnswers = hold;

      final answers = [for (var i = 0; i < 5; i++) world.checker.check()];
      await pumpEventQueue();
      hold.complete();
      final results = await Future.wait(answers);

      expect(results, everyElement(isTrue));
      expect(world.server.asked, hasLength(1));

      // Later it is asked again.
      world.server.holdAnswers = null;
      await world.checker.check();
      expect(world.server.asked, hasLength(2));
    });

    test('asks even while the device has no network, and that alone does not make the app online', () async {
      final world = await _start();
      world.reachability.setDeviceOnline(false);

      final there = await world.checker.check();

      expect(there, isTrue);
      expect(world.server.asked, hasLength(1));
      expect(world.state.serverUp, isTrue);
      expect(world.state.offline, isTrue, reason: 'the device decides');
    });

    test(
      'a container that is gone while the question is on its way is no problem',
      () async {
        final world = await _start();
        final hold = Completer<void>();
        world.server.holdAnswers = hold;

        final answer = world.checker.check();
        await pumpEventQueue();
        world.container.dispose();
        hold.complete();

        expect(await answer, isTrue);
      },
    );
  });

  group('suspect', () {
    test(
      'a doubt that the server settles: it is there, and nothing changes',
      () async {
        final world = await _start();
        final heard = <bool>[];
        world.container.listen(
          serverReachabilityProvider,
          (_, next) => heard.add(next.online),
        );

        final there = await world.checker.suspect();

        expect(there, isTrue);
        expect(heard, isEmpty);
        expect(world.server.asked, hasLength(1));
      },
    );

    test(
      'a doubt that the server does not settle: the app is offline',
      () async {
        final world = await _start();
        world.server.there = false;

        final there = await world.checker.suspect();

        expect(there, isFalse);
        expect(world.state.offline, isTrue);
      },
    );

    test('the device has no network: the app is offline already, and nobody is asked', () async {
      final world = await _start();
      world.reachability.setDeviceOnline(false);

      final there = await world.checker.suspect();

      expect(there, isFalse);
      expect(world.server.asked, isEmpty);
      expect(world.server.missed, 0);
    });

    test('an app that does not announce the connection (the tests) believes the doubt at once', () async {
      final world = await _start(announce: false);

      final there = await world.checker.suspect();

      expect(there, isFalse);
      expect(world.state.offline, isTrue);
      expect(world.server.asked, isEmpty);
    });
  });
}
