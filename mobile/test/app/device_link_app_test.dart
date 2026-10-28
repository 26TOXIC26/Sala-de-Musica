import 'package:app/app/router/app_routes.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_backend.dart';
import '../helpers/fake_room_socket.dart';
import '../helpers/pump_app.dart';

// The app keeps the player socket of this device running on every page (mini phase
// 7.5): a friend who got the device can play and pause its music while the user is on
// another page.

void main() {
  testWidgets('signed in: the device registers and its player socket opens, on '
      'the Home page', (tester) async {
    final backend = FakeAuthBackend()
      ..validAccess = fakeLogin.accessToken
      ..validRefresh = fakeLogin.refreshToken;
    final sockets = FakeRoomSockets();
    await pumpApp(
      tester,
      location: AppRoutes.home,
      signedIn: true,
      adapter: backend.adapter,
      roomSockets: sockets,
      deviceLink: true,
    );

    expect(backend.registerBodies, hasLength(1));
    final players = sockets.sockets.where(
      (socket) => socket.address.queryParameters['player'] == '1',
    );
    expect(players, hasLength(1));
    expect(players.single.address.path, '/ws/devices/device-1/');
  });

  testWidgets('signed out: no registration and no socket', (tester) async {
    final backend = FakeAuthBackend();
    final sockets = FakeRoomSockets();
    await pumpApp(
      tester,
      location: AppRoutes.welcome,
      signedIn: false,
      adapter: backend.adapter,
      roomSockets: sockets,
      deviceLink: true,
    );

    expect(backend.registerBodies, isEmpty);
    expect(sockets.sockets, isEmpty);
  });
}
