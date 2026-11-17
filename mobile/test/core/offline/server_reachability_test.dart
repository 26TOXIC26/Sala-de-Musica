import 'package:app/core/api/api_client.dart';
import 'package:app/core/offline/server_reachability.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/offline_world.dart';

// The app learns from its own calls whether the server can be reached (bonus VI.4).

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

  test(
    'a call that gets no answer puts the app offline, and says since when',
    () async {
      final world = await startOfflineWorld(now: () => now);
      world.network.down = true;

      await expectLater(
        world.container.read(dioProvider).get<Object?>('playlists/'),
        throwsA(isA<DioException>()),
      );

      final state = world.container.read(serverReachabilityProvider);
      expect(state.offline, isTrue);
      expect(state.offlineSince, now);
    },
  );

  test('the next call that is answered puts it back online', () async {
    final world = await startOfflineWorld(now: () => now);
    world.network.down = true;
    await world.container
        .read(dioProvider)
        .get<Object?>('playlists/')
        .then((_) {}, onError: (_) {});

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
      await dio.get<Object?>('playlists/').then((_) {}, onError: (_) {});
      world.network.down = false;
      await dio.get<Object?>('playlists/');

      expect(heard, [false, true]);
    },
  );
}
