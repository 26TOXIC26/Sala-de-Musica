import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../config/server_address.dart';

/// The address of the socket of one room: `ws://host:8000/ws/events/<id>/?token=<access>`.
///
/// A WebSocket starts as an HTTP call, so the server address is turned into a socket
/// address: `http` becomes `ws` and `https` becomes `wss` (the secure one). A browser and a
/// phone app cannot put a header on a socket, so the access token goes in the address
/// (the backend reads it in `core/ws_auth.py`).
Uri roomSocketAddress({
  required String serverAddress,
  required String eventId,
  required String token,
}) {
  return _socketAddress(serverAddress, 'events', eventId, token);
}

/// The address of the socket of one playlist: `ws://host:8000/ws/playlists/<id>/?token=<access>`
/// (see [roomSocketAddress]).
Uri playlistSocketAddress({
  required String serverAddress,
  required String playlistId,
  required String token,
}) {
  return _socketAddress(serverAddress, 'playlists', playlistId, token);
}

/// The address of the socket of one device: `ws://host:8000/ws/devices/<id>/?token=<access>`,
/// with `&player=1` for the device itself (it gets the commands; see
/// [roomSocketAddress]).
Uri deviceSocketAddress({
  required String serverAddress,
  required String deviceId,
  required String token,
  bool player = false,
}) {
  return _socketAddress(
    serverAddress,
    'devices',
    deviceId,
    token,
    extra: player ? const {'player': '1'} : const {},
  );
}

/// The address of the heartbeat socket: `ws://host:8000/ws/live/` (see [roomSocketAddress]). It has
/// **no token**: it carries nothing but the answer to a ping, so it works before the login too.
Uri liveSocketAddress({required String serverAddress}) {
  final base = Uri.parse(cleanServerAddress(serverAddress));
  return Uri(
    scheme: base.scheme == 'https' ? 'wss' : 'ws',
    host: base.host,
    port: base.hasPort ? base.port : null,
    // The last empty part is the `/` at the end: the backend needs it.
    pathSegments: const ['ws', 'live', ''],
  );
}

Uri _socketAddress(
  String serverAddress,
  String kind,
  String id,
  String token, {
  Map<String, String> extra = const {},
}) {
  final base = Uri.parse(cleanServerAddress(serverAddress));
  return Uri(
    scheme: base.scheme == 'https' ? 'wss' : 'ws',
    host: base.host,
    port: base.hasPort ? base.port : null,
    // The last empty part is the `/` at the end: the backend needs it.
    pathSegments: ['ws', kind, id, ''],
    queryParameters: {'token': token, ...extra},
  );
}

/// An open (or opening) connection to the socket of a room.
///
/// This is only the *shape* of a connection (what the app asks of it). The real one is
/// [ChannelRoomSocket]. A test uses a fake one, so no test uses the network.
abstract class RoomSocket {
  /// Finishes when the connection is open. It fails when the server refuses it (a
  /// browser only says that it failed, whatever the reason) or cannot be reached.
  Future<void> get ready;

  /// The text messages of the server. The stream ends when the connection is closed.
  Stream<String> get messages;

  /// Sends a text message.
  void send(String text);

  /// Closes the connection. Closing it twice is fine.
  Future<void> close();
}

/// A [RoomSocket] made on a real `WebSocketChannel` (the package `web_socket_channel`
/// works in a browser and on a phone).
class ChannelRoomSocket implements RoomSocket {
  ChannelRoomSocket(this._channel);

  final WebSocketChannel _channel;

  @override
  Future<void> get ready => _channel.ready;

  @override
  Stream<String> get messages =>
      _channel.stream.where((m) => m is String).cast();

  @override
  void send(String text) => _channel.sink.add(text);

  @override
  Future<void> close() => _channel.sink.close();
}

/// Opens a connection to an address.
typedef RoomSocketConnector = RoomSocket Function(Uri address);

/// What the app uses to open a connection. A test gives a fake one.
final roomSocketConnectorProvider = Provider<RoomSocketConnector>(
  (ref) =>
      (address) => ChannelRoomSocket(WebSocketChannel.connect(address)),
);
