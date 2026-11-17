import 'package:app/core/api/api_client.dart';
import 'package:app/core/api/api_exception.dart';
import 'package:app/core/offline/server_reachability.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/offline_world.dart';

// The app learns from its own calls whether the server can be reached (bonus VI.4), asks before it
// believes that the server is gone, and follows the network of the device.

void main() {
  final now = DateTime(2026, 11, 17, 9, 30);

  test('the app starts online', () async {
    final world = await startOfflineWorld(now: () => now);
    expect(world.container.read(serverReachabilityProvider).online, isTrue);
    expect(
      world.container.read(serverReachabilityProvider).offlineSince,
      isNull,
    );
  });

  group('a call that cannot reach the server', () {
    test('is a doubt, and a question that gets no answer puts the app offline (and says since when)', () async {
      final world = await startOfflineWorld(now: () => now);
      world.network.down = true;

      await expectLater(
        world.container.read(dioProvider).get<Object?>('playlists/'),
        throwsA(isA<DioException>()),
      );
      await pumpEventQueue();

      final state = world.container.read(serverReachabilityProvider);
      expect(state.offline, isTrue);
      expect(state.offlineSince, now);
    });

    test('while the server answers the question it is only a doubt: the app stays online', () async {
      final world = await startOfflineWorld(now: () => now);
      final heard = <bool>[];
      world.container.listen(
        serverReachabilityProvider,
        (_, next) => heard.add(next.online),
      );
      // One call fails (a browser that refused it), and the server is there for the next one.
      world.backend.playlistsAnswer = (options) async =>
          throw DioException.connectionError(
            requestOptions: options,
            reason: 'one call that failed alone',
          );

      await world.container
          .read(dioProvider)
          .get<Object?>('playlists/')
          .then((_) {}, onError: (_) {});
      await pumpEventQueue();

      expect(
        world.backend.log.where((line) => line.contains('health/')),
        hasLength(1),
        reason: 'the app asked, once',
      );
      expect(world.container.read(serverReachabilityProvider).online, isTrue);
      expect(heard, isEmpty);
    });
  });

  test('the next call that is answered puts it back online', () async {
    final world = await startOfflineWorld(now: () => now);
    world.network.down = true;
    await world.container
        .read(dioProvider)
        .get<Object?>('playlists/')
        .then((_) {}, onError: (_) {});
    await pumpEventQueue();
    expect(world.container.read(serverReachabilityProvider).offline, isTrue);

    world.network.down = false;
    await world.container.read(dioProvider).get<Object?>('playlists/');

    expect(world.container.read(serverReachabilityProvider).online, isTrue);
  });

  test('a server that answers "no" is still a server that is there', () async {
    final world = await startOfflineWorld(now: () => now);
    world.backend.playlistsAnswer = (options) async =>
        jsonAnswer('{"detail":"boom"}', 500);

    await world.container
        .read(dioProvider)
        .get<Object?>('playlists/')
        .then((_) {}, onError: (_) {});

    expect(world.container.read(serverReachabilityProvider).online, isTrue);
  });

  test('a call that reached the server and waited too long says nothing (the server is only slow)', () async {
    final world = await startOfflineWorld(now: () => now);
    final heard = <bool>[];
    world.container.listen(
      serverReachabilityProvider,
      (_, next) => heard.add(next.online),
    );
    for (final type in [
      DioExceptionType.receiveTimeout,
      DioExceptionType.sendTimeout,
    ]) {
      world.backend.playlistsAnswer = (options) async =>
          throw DioException(requestOptions: options, type: type);
      await world.container
          .read(dioProvider)
          .get<Object?>('playlists/')
          .then((_) {}, onError: (_) {});
      await pumpEventQueue();
    }

    expect(heard, isEmpty);
    expect(world.container.read(serverReachabilityProvider).online, isTrue);
    expect(
      world.backend.log.where((line) => line.contains('health/')),
      isEmpty,
      reason: 'a slow server is not asked again',
    );
  });

  test(
    'a listener hears about the changes only, not about every call',
    () async {
      final world = await startOfflineWorld(now: () => now);
      final heard = <bool>[];
      world.container.listen(
        serverReachabilityProvider,
        (_, next) => heard.add(next.online),
      );
      final dio = world.container.read(dioProvider);

      await dio.get<Object?>('playlists/');
      await dio.get<Object?>('playlists/');
      world.network.down = true;
      await dio.get<Object?>('playlists/').then((_) {}, onError: (_) {});
      await pumpEventQueue();
      await dio.get<Object?>('playlists/').then((_) {}, onError: (_) {});
      await pumpEventQueue();
      world.network.down = false;
      await dio.get<Object?>('playlists/');

      expect(heard, [false, true]);
    },
  );

  group('the network of the device', () {
    test(
      'turned off puts the app offline even if the server still answers',
      () async {
        final world = await startOfflineWorld(now: () => now);
        final reachability = world.container.read(
          serverReachabilityProvider.notifier,
        );

        reachability.setDeviceOnline(false);

        final state = world.container.read(serverReachabilityProvider);
        expect(state.offline, isTrue);
        expect(state.serverUp, isTrue);
        expect(state.deviceOnline, isFalse);
        expect(state.offlineSince, now);
      },
    );

    test('turned on again puts the app back online, with no call', () async {
      final world = await startOfflineWorld(now: () => now);
      final reachability = world.container.read(
        serverReachabilityProvider.notifier,
      );
      reachability.setDeviceOnline(false);

      reachability.setDeviceOnline(true);

      final state = world.container.read(serverReachabilityProvider);
      expect(state.online, isTrue);
      expect(state.offlineSince, isNull);
    });

    test('turned on again is not enough if the server is away: it is still offline', () async {
      final world = await startOfflineWorld(now: () => now);
      final reachability = world.container.read(
        serverReachabilityProvider.notifier,
      );
      reachability
        ..setDeviceOnline(false)
        ..reportNoAnswer();

      reachability.setDeviceOnline(true);

      expect(world.container.read(serverReachabilityProvider).offline, isTrue);
      reachability.reportAnswer();
      expect(world.container.read(serverReachabilityProvider).online, isTrue);
    });

    test('the time of the first moment offline does not move while it stays offline', () async {
      var clock = now;
      final world = await startOfflineWorld(now: () => clock);
      final reachability = world.container.read(
        serverReachabilityProvider.notifier,
      );

      reachability.setDeviceOnline(false);
      clock = now.add(const Duration(minutes: 3));
      reachability.reportNoAnswer();

      expect(
        world.container.read(serverReachabilityProvider).offlineSince,
        now,
      );
    });

    test('while it is off, no call leaves the device: it fails at once, as with no network', () async {
      final world = await startOfflineWorld(now: () => now);
      final dio = world.container.read(dioProvider);
      world.container
          .read(serverReachabilityProvider.notifier)
          .setDeviceOnline(false);
      final reachedBefore = world.network.reached;

      Object? failure;
      try {
        await dio.get<Object?>('playlists/');
      } catch (error) {
        failure = error;
      }

      expect(failure, isA<DioException>());
      expect((failure! as DioException).type, DioExceptionType.connectionError);
      expect(ApiException.from(failure).kind, ApiErrorKind.noNetwork);
      expect(world.network.reached, reachedBefore, reason: 'nothing was sent');
      expect(
        world.backend.log.where((line) => line.contains('playlists/')),
        isEmpty,
      );
    });

    test('when it is back the calls go out again', () async {
      final world = await startOfflineWorld(now: () => now);
      final reachability = world.container.read(
        serverReachabilityProvider.notifier,
      );
      reachability.setDeviceOnline(false);
      reachability.setDeviceOnline(true);

      final answer = await world.container
          .read(dioProvider)
          .get<Object?>('playlists/');

      expect(answer.statusCode, 200);
    });
  });
}
