import 'package:app/core/config/server_address_provider.dart';
import 'package:app/core/realtime/link_health.dart';
import 'package:app/core/realtime/socket_link.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_room_socket.dart';
import '../../helpers/pump_app.dart';

// The live link tells the health of the links of the app when it is lost and when it is
// live again or ends (mini phase 6.5): the one Reconnecting… pill follows it.

/// The access token that the link reads (a test sets it to `null`: nobody is logged in).
String? _token = 'access';

/// A notifier that owns a link, like the one of a room or of a playlist.
class _Owner extends Notifier<RoomLinkStatus> {
  late SocketLink link;

  @override
  RoomLinkStatus build() {
    link = SocketLink(
      ref: ref,
      address: (server, token) => Uri.parse('ws://example.com/ws/?t=$token'),
      token: () => _token,
      catchUp: () async {},
      onMessage: (_) {},
      onStatus: (status) => state = status,
    );
    ref.onDispose(link.stop);
    return RoomLinkStatus.connecting;
  }
}

final _owner = NotifierProvider<_Owner, RoomLinkStatus>(_Owner.new);

class _Setup {
  _Setup(this.container, this.sockets, this.wait);

  final ProviderContainer container;
  final FakeRoomSockets sockets;
  final FakeWait wait;

  LinkHealth get health => container.read(linkHealthProvider);
  RoomLinkStatus get status => container.read(_owner);

  /// Starts the link and opens its first connection.
  Future<void> live() async {
    container.read(_owner.notifier).link.start();
    await pumpEventQueue();
    sockets.last.open();
    await pumpEventQueue();
  }
}

Future<_Setup> _setUp() async {
  _token = 'access';
  final sockets = FakeRoomSockets();
  final wait = FakeWait();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(await fakePreferences()),
      sockets.override,
      wait.override,
    ],
  );
  addTearDown(container.dispose);
  container.listen(_owner, (_, _) {});
  return _Setup(container, sockets, wait);
}

void main() {
  test('live: not lost; lost: lost; live again: not lost', () async {
    final s = await _setUp();
    await s.live();
    expect(s.status, RoomLinkStatus.live);
    expect(s.health.anyLost, isFalse);

    s.sockets.last.lose();
    await pumpEventQueue();
    expect(s.status, RoomLinkStatus.reconnecting);
    expect(s.health.anyLost, isTrue);

    s.wait.finish(reconnectDelay(0));
    await pumpEventQueue();
    s.sockets.last.open();
    await pumpEventQueue();
    expect(s.status, RoomLinkStatus.live);
    expect(s.health.anyLost, isFalse);
  });

  test('stopped while it is lost: not lost any more', () async {
    final s = await _setUp();
    await s.live();
    s.sockets.last.lose();
    await pumpEventQueue();
    expect(s.health.anyLost, isTrue);

    s.container.read(_owner.notifier).link.stop();

    expect(s.health.anyLost, isFalse);
  });

  test('its owner is closed while it is lost: not lost any more', () async {
    final s = await _setUp();
    await s.live();
    s.sockets.last.lose();
    await pumpEventQueue();

    s.container.invalidate(_owner);
    await pumpEventQueue();

    expect(s.health.anyLost, isFalse);
  });

  test('nobody is logged in any more at the next try: the link ends, it is not lost', () async {
    final s = await _setUp();
    await s.live();
    s.sockets.last.lose();
    await pumpEventQueue();
    expect(s.health.anyLost, isTrue);

    _token = null;
    s.wait.finish(reconnectDelay(0));
    await pumpEventQueue();

    expect(s.health.anyLost, isFalse);
    // No new connection.
    expect(s.sockets.sockets, hasLength(1));
  });
}
