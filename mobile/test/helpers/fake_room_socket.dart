import 'dart:async';

import 'package:app/core/clock/clock.dart';
import 'package:app/core/realtime/room_socket.dart';
import 'package:app/core/realtime/socket_link.dart';
import 'package:app/data/device_link.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

class FakeRoomSocket implements RoomSocket {
  FakeRoomSocket(this.address);

  final Uri address;

  final Completer<void> _ready = Completer<void>();
  final StreamController<String> _messages = StreamController<String>();

  final List<String> sent = [];

  bool closed = false;

  @override
  Future<void> get ready => _ready.future;

  @override
  Stream<String> get messages => _messages.stream;

  @override
  void send(String text) {
    if (closed) throw StateError('The connection is closed.');
    sent.add(text);
  }

  @override
  Future<void> close() async {
    closed = true;
    if (!_messages.isClosed) unawaited(_messages.close());
  }

  void open() => _ready.complete();

  void refuse([Object error = 'refused']) => _ready.completeError(error);

  void receive(String text) => _messages.add(text);

  void lose() => unawaited(_messages.close());

  void breakWith(Object error) => _messages.addError(error);
}

class FakeRoomSockets {
  final List<FakeRoomSocket> sockets = [];

  RoomSocket connect(Uri address) {
    final socket = FakeRoomSocket(address);
    sockets.add(socket);
    return socket;
  }

  FakeRoomSocket get last => sockets.last;

  Override get override =>
      roomSocketConnectorProvider.overrideWithValue(connect);
}

class FakeWait {
  final List<Duration> asked = [];

  final List<(Duration, Completer<void>)> _pending = [];

  Future<void> call(Duration time) {
    asked.add(time);
    final done = Completer<void>();
    _pending.add((time, done));
    return done.future;
  }

  int waiting(Duration time) =>
      _pending.where((p) => p.$1 == time && !p.$2.isCompleted).length;

  void finish(Duration time) {
    final pending = _pending.firstWhere(
      (p) => p.$1 == time && !p.$2.isCompleted,
      orElse: () => throw StateError('Nobody waits for $time.'),
    );
    pending.$2.complete();
  }

  Override get override => waitProvider.overrideWithValue(call);
}

final Override quietRoomSocketOverride = roomSocketConnectorProvider
    .overrideWithValue(FakeRoomSocket.new);

final Override quietDeviceLinkOverride = deviceLinkProvider.overrideWith(
  _QuietDeviceLink.new,
);

class _QuietDeviceLink extends DeviceLink {
  @override
  RoomLinkStatus build() => RoomLinkStatus.connecting;
}

final Override quietRoomWaitOverride = waitProvider.overrideWithValue(
  (time) => Completer<void>().future,
);
