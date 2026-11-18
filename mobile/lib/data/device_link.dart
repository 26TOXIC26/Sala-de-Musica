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

class DeviceLink extends Notifier<RoomLinkStatus> {
  SocketLink? _link;

  String? _lastState;

  @override
  RoomLinkStatus build() {
    _lastState = null;
    if (ref.watch(loginStatusProvider) != LoginStatus.signedIn) {
      return RoomLinkStatus.connecting;
    }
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

final deviceLinkProvider = NotifierProvider<DeviceLink, RoomLinkStatus>(
  DeviceLink.new,
);
