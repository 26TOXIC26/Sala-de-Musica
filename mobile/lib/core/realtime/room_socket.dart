import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../config/server_address.dart';

Uri roomSocketAddress({
  required String serverAddress,
  required String eventId,
  required String token,
}) {
  return _socketAddress(serverAddress, 'events', eventId, token);
}

Uri playlistSocketAddress({
  required String serverAddress,
  required String playlistId,
  required String token,
}) {
  return _socketAddress(serverAddress, 'playlists', playlistId, token);
}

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

Uri liveSocketAddress({required String serverAddress}) {
  final base = Uri.parse(cleanServerAddress(serverAddress));
  return Uri(
    scheme: base.scheme == 'https' ? 'wss' : 'ws',
    host: base.host,
    port: base.hasPort ? base.port : null,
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
    pathSegments: ['ws', kind, id, ''],
    queryParameters: {'token': token, ...extra},
  );
}

abstract class RoomSocket {
  Future<void> get ready;

  Stream<String> get messages;

  void send(String text);

  Future<void> close();
}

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

typedef RoomSocketConnector = RoomSocket Function(Uri address);

final roomSocketConnectorProvider = Provider<RoomSocketConnector>(
  (ref) =>
      (address) => ChannelRoomSocket(WebSocketChannel.connect(address)),
);
