import 'dart:async';

import 'package:app/core/clock/clock.dart';
import 'package:app/core/realtime/room_socket.dart';
import 'package:app/core/realtime/socket_link.dart';
import 'package:app/data/device_link.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

/// A connection to the socket of a room, for a test. It does nothing by itself: the test
/// opens it ([open]), refuses it ([refuse]), sends a message as the server ([receive]),
/// and loses it ([lose], [breakWith]).
class FakeRoomSocket implements RoomSocket {
  FakeRoomSocket(this.address);

  /// The address that the app asked for.
  final Uri address;

  final Completer<void> _ready = Completer<void>();
  final StreamController<String> _messages = StreamController<String>();

  /// What the app sent.
  final List<String> sent = [];

  /// Did the app close it?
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

  /// The server accepts the connection.
  void open() => _ready.complete();

  /// The server refuses the connection (a browser only says it failed).
  void refuse([Object error = 'refused']) => _ready.completeError(error);

  /// The server sends a text message.
  void receive(String text) => _messages.add(text);

  /// The server closes the connection.
  void lose() => unawaited(_messages.close());

  /// The connection breaks with a problem.
  void breakWith(Object error) => _messages.addError(error);
}

/// All the connections that the app opens in a test, in order.
class FakeRoomSockets {
  final List<FakeRoomSocket> sockets = [];

  RoomSocket connect(Uri address) {
    final socket = FakeRoomSocket(address);
    sockets.add(socket);
    return socket;
  }

  FakeRoomSocket get last => sockets.last;

  /// Put this in the `overrides` of a test.
  Override get override =>
      roomSocketConnectorProvider.overrideWithValue(connect);
}

/// A fake for [waitProvider]: nothing finishes until the test says so, and it writes
/// down every time that it was asked to wait.
class FakeWait {
  /// The times that the app asked to wait, in order.
  final List<Duration> asked = [];

  final List<(Duration, Completer<void>)> _pending = [];

  Future<void> call(Duration time) {
    asked.add(time);
    final done = Completer<void>();
    _pending.add((time, done));
    return done.future;
  }

  /// How many waits of exactly [time] have not finished yet.
  int waiting(Duration time) =>
      _pending.where((p) => p.$1 == time && !p.$2.isCompleted).length;

  /// Finishes the oldest wait of exactly [time] that is not finished. It fails the test
  /// when there is none.
  void finish(Duration time) {
    final pending = _pending.firstWhere(
      (p) => p.$1 == time && !p.$2.isCompleted,
      orElse: () => throw StateError('Nobody waits for $time.'),
    );
    pending.$2.complete();
  }

  /// Put this in the `overrides` of a test.
  Override get override => waitProvider.overrideWithValue(call);
}

/// What [pumpApp] uses when a test does not give its own: a connection that never opens
/// and a wait that never ends, so a page of a room does not use the network or start a
/// timer by mistake.
final Override quietRoomSocketOverride = roomSocketConnectorProvider
    .overrideWithValue(FakeRoomSocket.new);

/// The player socket of this device, quiet: it registers nothing and opens nothing. The
/// app starts it for every page, so a test sees no call that it did not ask for (a test
/// of the device link uses the real one).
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
