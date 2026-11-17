import 'dart:typed_data';

import 'package:app/core/api/api_client.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:app/data/auth_controller.dart';
import 'package:app/data/auth_session.dart';
import 'package:app/data/offline_sync.dart';
import 'package:app/data/token_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_auth_backend.dart';
import 'memory_token_store.dart';
import 'pump_app.dart';

/// The fake backend behind a switch (bonus VI.4, *Offline Mode*): while [down] is `true`
/// nothing answers (no network), and while it is `false` the fake backend answers.
class SwitchableNetwork implements HttpClientAdapter {
  SwitchableNetwork(this.inner);

  final HttpClientAdapter inner;

  bool down = false;

  /// How many calls reached the fake backend (a call that found the network down does not
  /// count).
  int reached = 0;

  /// After this many calls reached the backend, the network goes down (to cut a
  /// synchronisation in the middle). `null`: never.
  int? goesDownAfter;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (down) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'No network (a fake, for the test).',
      );
    }
    reached++;
    final answer = await inner.fetch(options, requestStream, cancelFuture);
    final limit = goesDownAfter;
    if (limit != null && reached >= limit) down = true;
    return answer;
  }

  @override
  void close({bool force = false}) => inner.close(force: force);
}

/// A login that the fake backend accepts.
const offlineLogin = AuthSession(
  accessToken: 'access-1',
  refreshToken: 'refresh-1',
);

/// The id of the seed playlist of the fake backend.
const seedPlaylistId = 'bc1cc07a-3f31-418b-8019-ea0094138a6c';

/// Everything a test of the offline mode needs: a container, the fake backend, the switch.
class OfflineWorld {
  OfflineWorld(this.container, this.backend, this.network, this.preferences);

  final ProviderContainer container;
  final FakeAuthBackend backend;
  final SwitchableNetwork network;
  final SharedPreferences preferences;

  OfflineSync get sync => container.read(offlineSyncProvider.notifier);
  OfflineSyncState get syncState => container.read(offlineSyncProvider);
}

/// Starts the app's providers for a test, signed in as Alice, with the network up.
///
/// - [preferences]: give the preferences of an earlier [startOfflineWorld] to pretend the app
///   was closed and opened again (the saved copy and the waiting changes are in them).
/// - [now]: the time of the app (a fixed one, or a function the test moves).
/// - [probeEvery]: how often the app asks *are you there?* while offline. The default is an
///   hour, so no timer fires in a test that does not look at it.
/// - [overrides]: more providers to replace (the fake wait of the green strip, for example).
Future<OfflineWorld> startOfflineWorld({
  SharedPreferences? preferences,
  FakeAuthBackend? backend,
  DateTime Function()? now,
  Duration probeEvery = const Duration(hours: 1),
  List<Override> overrides = const [],
}) async {
  final fake = backend ?? FakeAuthBackend();
  final network = SwitchableNetwork(fake.adapter);
  final saved = preferences ?? await fakePreferences();
  final container = ProviderContainer(
    overrides: [
      if (now != null) clockProvider.overrideWithValue(now),
      sharedPreferencesProvider.overrideWithValue(saved),
      clientInfoProvider.overrideWithValue(fakeClientInfo),
      httpClientAdapterProvider.overrideWithValue(network),
      tokenStoreProvider.overrideWithValue(MemoryTokenStore(offlineLogin)),
      offlineProbeIntervalProvider.overrideWithValue(probeEvery),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  await container.read(authControllerProvider.future);
  return OfflineWorld(container, fake, network, saved);
}
