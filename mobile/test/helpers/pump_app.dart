import 'package:app/app/music_room_app.dart';
import 'package:app/app/router/app_router.dart';
import 'package:app/app/router/app_routes.dart';
import 'package:app/core/api/api_client.dart';
import 'package:app/core/api/client_info.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:app/data/token_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_http_adapter.dart';
import 'memory_token_store.dart';

/// What the app says about itself in the tests (the 3 headers).
const fakeClientInfo = ClientInfo(
  platform: 'Android',
  deviceModel: 'Pixel 8',
  appVersion: '0.1.0',
);

/// A fake place to save settings, for a test. It starts with [values].
///
/// Nothing is written on the real disk.
Future<SharedPreferences> fakePreferences([
  Map<String, Object> values = const {},
]) async {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

/// Starts the whole app for a test, and returns its router.
///
/// - [location]: the address where the app starts.
/// - [preferences]: the place where settings are saved. Give the same one to
///   a second call to pretend that the app was closed and opened again.
/// - [adapter]: the fake network. By default nothing answers (the server is
///   off), so no test can use the real network by mistake.
/// - [tokenStore]: the place where the login is saved. By default it is in
///   memory, so no test touches the real storage of a phone.
/// - [settle]: wait until nothing moves any more (`pumpAndSettle`). Give
///   `false` for a page that always has something moving, like the style
///   guide with its spinners: `pumpAndSettle` would never finish there, so the
///   test waits [settleTime] instead (one second by default). A page with a
///   countdown (Verify email) also needs `false`, because `pumpAndSettle` would
///   wait for the whole countdown. Give `Duration.zero` to see it at the start.
Future<GoRouter> pumpApp(
  WidgetTester tester, {
  String location = AppRoutes.home,
  SharedPreferences? preferences,
  HttpClientAdapter? adapter,
  TokenStore? tokenStore,
  bool settle = true,
  Duration settleTime = const Duration(seconds: 1),
}) async {
  final saved = preferences ?? await fakePreferences();
  final router = createRouter(initialLocation: location);
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(saved),
        clientInfoProvider.overrideWithValue(fakeClientInfo),
        tokenStoreProvider.overrideWithValue(tokenStore ?? MemoryTokenStore()),
        httpClientAdapterProvider.overrideWithValue(
          adapter ?? FakeHttpAdapter.down(),
        ),
      ],
      child: MusicRoomApp(router: router),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(settleTime);
  }
  return router;
}
