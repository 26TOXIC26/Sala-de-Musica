import 'package:app/app/music_room_app.dart';
import 'package:app/app/router/app_router.dart';
import 'package:app/app/router/app_routes.dart';
import 'package:app/app/router/route_guard.dart';
import 'package:app/core/api/api_client.dart';
import 'package:app/core/api/client_info.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:app/core/offline/server_reachability.dart';
import 'package:app/data/auth_session.dart';
import 'package:app/data/login_status.dart';
import 'package:app/data/player_controller.dart';
import 'package:app/data/token_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_audio_engine.dart';
import 'fake_http_adapter.dart';
import 'fake_room_socket.dart';
import 'memory_token_store.dart';

const fakeClientInfo = ClientInfo(
  platform: 'Android',
  deviceModel: 'Pixel 8',
  appVersion: '0.1.0',
);

const fakeLogin = AuthSession(
  accessToken: 'test-access-token',
  refreshToken: 'test-refresh-token',
);

Future<SharedPreferences> fakePreferences([
  Map<String, Object> values = const {},
]) async {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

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
  bool announceConnection = false,
  Size? window,
  bool settle = true,
  Duration settleTime = const Duration(seconds: 1),
}) async {
  if (window != null) {
    tester.view.physicalSize = window;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  } else if (tester.view.physicalSize == _defaultTestWindow &&
      tester.view.devicePixelRatio == _defaultTestPixelRatio) {
    tester.view.physicalSize = const Size(390, 600) * _defaultTestPixelRatio;
    addTearDown(tester.view.reset);
  }
  final saved = preferences ?? await fakePreferences();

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
        audioEngineProvider.overrideWithValue(audioEngine ?? FakeAudioEngine()),
        routerProvider.overrideWith(
          (ref) => createRouter(ref, initialLocation: location),
        ),
        roomSockets?.override ?? quietRoomSocketOverride,
        roomWait?.override ?? quietRoomWaitOverride,
        if (!deviceLink) quietDeviceLinkOverride,
        announceConnectionProvider.overrideWithValue(announceConnection),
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

const _defaultTestWindow = Size(2400, 1800);
const _defaultTestPixelRatio = 3.0;
