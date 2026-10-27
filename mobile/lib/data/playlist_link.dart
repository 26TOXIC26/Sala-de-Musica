import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/realtime/room_socket.dart';
import '../core/realtime/socket_link.dart';
import 'auth_controller.dart';
import 'playlist.dart';
import 'playlist_detail_controller.dart';

/// The live link of one playlist: it keeps a **WebSocket** open while the editor is open, and
/// shows every list of songs that the backend sends ([PlaylistDetailController.applySynced]).
///
/// When somebody moves, adds or removes a song, the backend sends
/// `{"type": "PLAYLIST_SYNCED", "version": 3, "tracks": [...]}` to everybody who listens to
/// the playlist (see `apps/playlists/consumers.py`); the list has **all** the songs, in
/// order. The connection, the pings and the waiting before a new try are the ones of
/// [SocketLink], like the live room.
///
/// - It connects when the playlist is **loaded** (a playlist that cannot be loaded has no
///   link), and it stops when the page is closed, when the user logs out, or when the
///   playlist cannot be loaded any more (a 404, a conflict that cannot be resolved).
/// - Before each new try it reads the playlist again ([PlaylistDetailController.catchUp]).
/// - The status tells the page what the bar *Real-time sync active* says.
class PlaylistLink extends Notifier<RoomLinkStatus> {
  PlaylistLink(this.playlistId);

  final String playlistId;

  @override
  RoomLinkStatus build() {
    // Only *who is logged in* matters (a renewed token does not restart the link).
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
        // The playlist is gone: no link until *Try again* loads it.
        started = false;
        link.stop();
        state = RoomLinkStatus.connecting;
      }
    }, fireImmediately: true);
    ref.onDispose(link.stop);
    return RoomLinkStatus.connecting;
  }

  /// One message of the server. Only `PLAYLIST_SYNCED` matters (a `pong`, or anything that
  /// this app does not know, is ignored).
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

/// The live link of the playlist with this id, for its editor to watch (it is closed with
/// the page).
final playlistLinkProvider = NotifierProvider.autoDispose
    .family<PlaylistLink, RoomLinkStatus, String>(PlaylistLink.new);
