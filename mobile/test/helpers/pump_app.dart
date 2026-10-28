import 'package:app/app/music_room_app.dart';
import 'package:app/app/router/app_router.dart';
import 'package:app/app/router/app_routes.dart';
import 'package:app/app/router/route_guard.dart';
import 'package:app/core/api/api_client.dart';
import 'package:app/core/api/client_info.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:app/data/auth_session.dart';
import 'package:app/data/login_status.dart';
import 'package:app/data/player_controller.dart';
import 'package:app/data/token_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_audio_engine.dart';
import 'fake_http_adapter.dart';
import 'fake_room_socket.dart';
import 'memory_token_store.dart';

/// What the app says about itself in the tests (the 3 headers).
const fakeClientInfo = ClientInfo(
  platform: 'Android',
  deviceModel: 'Pixel 8',
  appVersion: '0.1.0',
);

/// The login of a user who is signed in, in a test.
const fakeLogin = AuthSession(
  accessToken: 'test-access-token',
  refreshToken: 'test-refresh-token',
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
/// - [signedIn]: is the user signed in when the app starts? By default it
///   depends on the address: a user who is **not** signed in cannot open Home
///   or the other tabs (they go to Welcome), so a test that starts there gets a
///   login. A test that starts on Log in, Register, Verify email or Settings
///   starts signed out. Give `true` or `false` to say it yourself.
/// - [preferences]: the place where settings are saved. Give the same one to
///   a second call to pretend that the app was closed and opened again.
/// - [adapter]: the fake network. By default nothing answers (the server is
///   off), so no test can use the real network by mistake. (A user who is
///   signed in is then kept: the check of the saved login cannot be made.)
/// - [tokenStore]: the place where the login is saved. By default it is in
///   memory, so no test touches the real storage of a phone. It decides [signedIn]
///   when you give it.
/// - [clientInfo]: what the app says about itself (platform, device, version).
///   By default [fakeClientInfo].
/// - [audioEngine]: the fake sound of the app. By default a new one that nobody
///   looks at; give your own to see what the player asked it to do.
/// - [overrides]: more providers to replace, for example the source of the
///   social tokens.
/// - [roomSockets], [roomWait]: the fake connections and the fake waiting of the live link
///   of a room. By default the connection never opens and the wait never ends.
/// - [deviceLink]: `true` starts the real player socket of this device (7.5); by default
///   it is quiet (no registration, no socket).
/// - [settle]: wait until nothing moves any more (`pumpAndSettle`). Give
///   `false` for a page that always has something moving, like the style
///   guide with its spinners: `pumpAndSettle` would never finish there, so the
///   test waits [settleTime] instead (one second by default). A page with a
///   countdown (Verify email) also needs `false`, because `pumpAndSettle` would
///   wait for the whole countdown. The splash page moves all the time too, so a
///   test that waits on it needs `false`. Give `Duration.zero` to see the start.
Future<GoRouter> pumpApp(
  WidgetTester tester, {
  String location = AppRoutes.home,
  bool? signedIn,
  SharedPreferences? preferences,
  HttpClientAdapter? adapter,
  TokenStore? tokenStore,
  ClientInfo clientInfo = fakeClientInfo,
  FakeAudioEngine? audioEngine,
  List<Override> overrides = const [],
  FakeRoomSockets? roomSockets,
  FakeWait? roomWait,
  bool deviceLink = false,
  bool settle = true,
  Duration settleTime = const Duration(seconds: 1),
}) async {
  final saved = preferences ?? await fakePreferences();

  // Would the guard send a signed-out user away from this address? Then the
  // test needs a login to get there.
  final needsLogin =
      routeGuard(status: LoginStatus.signedOut, uri: Uri.parse(location)) !=
      null;
  final store =
      tokenStore ??
      MemoryTokenStore((signedIn ?? needsLogin) ? fakeLogin : null);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(saved),
        clientInfoProvider.overrideWithValue(clientInfo),
        tokenStoreProvider.overrideWithValue(store),
        httpClientAdapterProvider.overrideWithValue(
          adapter ?? FakeHttpAdapter.downAfterStart(),
        ),
        // No test makes a sound or touches the audio of the computer.
        audioEngineProvider.overrideWithValue(audioEngine ?? FakeAudioEngine()),
        // The same router as the real app, but it starts on [location].
        routerProvider.overrideWith(
          (ref) => createRouter(ref, initialLocation: location),
        ),
        // No test opens a real socket or starts a timer for the live link of a room
        // (a test that looks at the link gives its own [roomSockets] and [roomWait]).
        roomSockets?.override ?? quietRoomSocketOverride,
        roomWait?.override ?? quietRoomWaitOverride,
        // Nor the player socket of this device (7.5): it would register the device.
        if (!deviceLink) quietDeviceLinkOverride,
        ...overrides,
      ],
      child: const MusicRoomApp(),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(settleTime);
  }

  final container = ProviderScope.containerOf(
    tester.element(find.byType(MusicRoomApp)),
    listen: false,
  );
  return container.read(routerProvider);
}
