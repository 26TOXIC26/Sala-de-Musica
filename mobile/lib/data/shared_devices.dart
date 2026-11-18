import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_exception.dart';
import '../core/realtime/room_socket.dart';
import '../core/realtime/socket_link.dart';
import 'auth_controller.dart';
import 'device.dart';
import 'devices_repository.dart';
import 'my_profile_controller.dart';
import 'this_device.dart';
import 'track.dart';

class SharedDevicesController extends AsyncNotifier<List<SharedDevice>> {
  @override
  Future<List<SharedDevice>> build() async {
    await waitForProvider(
      ref.watch(myProfileProvider.selectAsync((profile) => profile.id)),
    );
    return ref.watch(devicesRepositoryProvider).fetchShared();
  }

  Future<void> reload() async {
    ref.invalidateSelf();
    try {
      await future;
    } catch (_) {}
  }

  Future<void> command(
    SharedDevice device,
    String action, {
    Track? track,
  }) async {
    try {
      await ref
          .read(devicesRepositoryProvider)
          .command(device.id, action, track: track);
    } on ApiException catch (problem) {
      if (problem.kind == ApiErrorKind.notFound) unawaited(reload());
      rethrow;
    }
  }

  void apply(
    String deviceId, {
    required bool isOnline,
    NowPlaying? nowPlaying,
  }) {
    final list = state.value;
    if (list == null) return;
    state = AsyncData([
      for (final device in list)
        device.id == deviceId
            ? device.withState(isOnline: isOnline, nowPlaying: nowPlaying)
            : device,
    ]);
  }

  void forget(String deviceId) {
    final list = state.value;
    if (list == null) return;
    state = AsyncData([
      for (final device in list)
        if (device.id != deviceId) device,
    ]);
  }
}

final sharedDevicesProvider =
    AsyncNotifierProvider<SharedDevicesController, List<SharedDevice>>(
      SharedDevicesController.new,
      retry: (retryCount, error) => null,
    );

class SharedDeviceLink extends Notifier<RoomLinkStatus> {
  SharedDeviceLink(this.deviceId);

  final String deviceId;

  @override
  RoomLinkStatus build() {
    final link = SocketLink(
      ref: ref,
      address: (serverAddress, token) => deviceSocketAddress(
        serverAddress: serverAddress,
        deviceId: deviceId,
        token: token,
      ),
      token: () => ref.read(authControllerProvider).value?.accessToken,
      catchUp: () => ref.read(sharedDevicesProvider.notifier).reload(),
      onMessage: _handle,
      onStatus: (status) => state = status,
      reportsHealth: false,
    );
    link.start();
    ref.onDispose(link.stop);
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
    final devices = ref.read(sharedDevicesProvider.notifier);
    switch (message['type']) {
      case 'STATE':
        devices.apply(
          deviceId,
          isOnline: message['online'] == true,
          nowPlaying: NowPlaying.fromAnswer(message['now_playing']),
        );
      case 'REVOKED' || 'REMOVED':
        devices.forget(deviceId);
    }
  }
}

final sharedDeviceLinkProvider = NotifierProvider.autoDispose
    .family<SharedDeviceLink, RoomLinkStatus, String>(SharedDeviceLink.new);
