import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/realtime/room_socket.dart';
import '../core/realtime/socket_link.dart';
import 'auth_controller.dart';
import 'device.dart';
import 'login_status.dart';
import 'player_controller.dart';
import 'this_device.dart';
import 'track.dart';

/// The player socket of this device (plan.md 5.11, mini phase 7.5): while the user is
/// logged in, this device is *online* for its owner and for the friends who got it. It
/// obeys their commands (`play`, `pause`, `play_track`) with the player of the app, and
/// it tells what it plays at every change of the song or of play and pause.
///
/// The app keeps it running from its start (`MusicRoomApp`). It waits for the
/// registration of this device ([thisDeviceProvider]); when the device is removed (from
/// another device of the user), the socket says `REMOVED`: the device registers again
/// and the link starts with the new id. It does not show *Reconnecting…*: nobody looks
/// at it (the pages that the user looks at have their own links).
class DeviceLink extends Notifier<RoomLinkStatus> {
  SocketLink? _link;

  /// What was sent last, so the same state is not sent twice.
  String? _lastState;

  @override
  RoomLinkStatus build() {
    _lastState = null;
    // Nobody is logged in: no device, no socket (and no call to the backend).
    if (ref.watch(loginStatusProvider) != LoginStatus.signedIn) {
      return RoomLinkStatus.connecting;
    }
    // Only the id: registering again with the same id keeps the same socket.
    final deviceId = ref.watch(
      thisDeviceProvider.select((device) => device.value?.id),
    );
    if (deviceId == null) return RoomLinkStatus.connecting;
    final link = SocketLink(
      ref: ref,
      address: (serverAddress, token) => deviceSocketAddress(
        serverAddress: serverAddress,
        deviceId: deviceId,
        token: token,
        player: true,
      ),
      token: () => ref.read(authControllerProvider).value?.accessToken,
      // Nothing to read again: the player sends its state when the link is live.
      catchUp: () async {},
      onMessage: _handle,
      onStatus: (status) {
        state = status;
        if (status == RoomLinkStatus.live) {
          _lastState = null;
          _sendState(ref.read(playerControllerProvider));
        }
      },
      reportsHealth: false,
    );
    _link = link;
    link.start();
    ref.onDispose(() {
      link.stop();
      if (identical(_link, link)) _link = null;
    });
    ref.listen(playerControllerProvider, (previous, next) => _sendState(next));
    return RoomLinkStatus.connecting;
  }

  void _handle(String text) {
    final Object? message;
    try {
      message = jsonDecode(text);
    } on FormatException {
      return;
    }
    if (message is! Map) return;
    switch (message['type']) {
      case 'COMMAND':
        _obey(message['action'], message['track']);
      case 'REMOVED':
        // This device was removed from the list: it registers again (a new id).
        ref.invalidate(thisDeviceProvider);
    }
  }

  void _obey(Object? action, Object? track) {
    final player = ref.read(playerControllerProvider.notifier);
    final now = ref.read(playerControllerProvider);
    switch (action) {
      case 'play':
        if (now.track != null && now.status != PlayStatus.playing) {
          unawaited(player.resume(remote: true));
        }
      case 'pause':
        if (now.status == PlayStatus.playing ||
            now.status == PlayStatus.loading) {
          unawaited(player.pause(remote: true));
        }
      case 'play_track':
        final song = Track.fromAnswer(track);
        if (song != null) unawaited(player.ensurePlaying(song));
    }
  }

  void _sendState(PlayerState player) {
    final link = _link;
    if (link == null) return;
    final text = jsonEncode({
      'action': 'state',
      'now_playing': nowPlayingBody(player),
    });
    if (text == _lastState) return;
    if (link.send(text)) _lastState = text;
  }
}

/// What a device says that it plays: the song (with its preview) and whether it plays.
Map<String, Object?> nowPlayingBody(PlayerState player) {
  final track = player.track;
  return {
    'track': track == null || track.previewUrl == null
        ? null
        : trackBody(track),
    'playing':
        player.status == PlayStatus.playing ||
        player.status == PlayStatus.loading,
  };
}

/// The player socket of this device.
final deviceLinkProvider = NotifierProvider<DeviceLink, RoomLinkStatus>(
  DeviceLink.new,
);
