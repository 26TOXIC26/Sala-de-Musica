import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/realtime/room_socket.dart';
import '../core/realtime/socket_link.dart';
import 'auth_controller.dart';
import 'playlist.dart';
import 'playlist_detail_controller.dart';

class PlaylistLink extends Notifier<RoomLinkStatus> {
  PlaylistLink(this.playlistId);

  final String playlistId;

  @override
  RoomLinkStatus build() {
    ref.watch(
      authControllerProvider.select((session) => session.value != null),
    );
    final link = SocketLink(
      ref: ref,
      address: (serverAddress, token) => playlistSocketAddress(
        serverAddress: serverAddress,
        playlistId: playlistId,
        token: token,
      ),
      token: () => ref.read(authControllerProvider).value?.accessToken,
      catchUp: () =>
          ref.read(playlistDetailProvider(playlistId).notifier).catchUp(),
      onMessage: _handle,
      onStatus: (status) => state = status,
    );
    var started = false;
    ref.listen(playlistDetailProvider(playlistId), (previous, detail) {
      if (detail.hasValue && !started) {
        started = true;
        link.start();
      } else if (detail.hasError && started) {
        started = false;
        link.stop();
        state = RoomLinkStatus.connecting;
      }
    }, fireImmediately: true);
    ref.onDispose(link.stop);
    return RoomLinkStatus.connecting;
  }

  void _handle(String text) {
    final Object? message;
    try {
      message = jsonDecode(text);
    } catch (error) {
      return;
    }
    if (message is! Map || message['type'] != 'PLAYLIST_SYNCED') return;
    final version = message['version'];
    final rows = message['tracks'];
    if (version is! num || rows is! List) return;
    ref.read(playlistDetailProvider(playlistId).notifier).applySynced([
      for (final row in rows) ?PlaylistTrack.fromAnswer(row),
    ], version.toInt());
  }
}

final playlistLinkProvider = NotifierProvider.autoDispose
    .family<PlaylistLink, RoomLinkStatus, String>(PlaylistLink.new);
