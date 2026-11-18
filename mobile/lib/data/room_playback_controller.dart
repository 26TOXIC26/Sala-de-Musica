import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_controller.dart';
import 'events_repository.dart';
import 'room_playback.dart';

/// The clock of one room, for its page: what plays **now** and since when, kept up to date by the live link
/// of the room (the message `PLAYBACK` of the WebSocket, see `LiveRoomLink`) and by the call
/// `GET events/{id}/playback/` ([refresh]) when the socket is not there. `null` until the first answer.
///
/// Every answer also teaches the phone the clock of the server ([ServerClock]), which is what lets every
/// phone play the same second of the same song.
class RoomPlaybackController extends Notifier<RoomPlayback?> {
  RoomPlaybackController(this.eventId);

  final String eventId;

  /// How many times the backend was asked: an answer that comes after a newer question is not used.
  int _asks = 0;

  @override
  RoomPlayback? build() {
    // Only *who is logged in* matters (a renewed token does not ask again).
    ref.watch(
      authControllerProvider.select((session) => session.value != null),
    );
    // Ask at once: the socket needs a moment to open, and its first message comes after.
    scheduleMicrotask(() {
      if (ref.mounted) unawaited(refresh());
    });
    return null;
  }

  /// A message of the clock (from the socket or from [refresh]). A message that is older than the one that the
  /// phone has (two ways in, one of them slow) is dropped.
  void apply(RoomPlayback playback) {
    if (!ref.mounted) return;
    ref.read(serverClockProvider).observe(playback.serverTimeMs);
    final current = state;
    if (current != null && playback.serverTimeMs < current.serverTimeMs) return;
    state = playback;
  }

  /// The pong of the socket carries the time of the server too: one more measure of the difference.
  void observeServerTime(int serverTimeMs) {
    if (!ref.mounted) return;
    ref.read(serverClockProvider).observe(serverTimeMs);
  }

  /// Asks the backend what plays now (the socket tells it by itself when it works; this is for the first
  /// moment, a phone that came back, and a message that never came). A problem is not told: the socket tries
  /// again by itself, and whoever needs the answer asks again.
  Future<void> refresh() async {
    final number = ++_asks;
    try {
      final playback = await ref
          .read(eventsRepositoryProvider)
          .fetchPlayback(eventId);
      if (!ref.mounted || number != _asks) return;
      apply(playback);
    } catch (_) {
      // The next try is in the hands of the sync of the room.
    }
  }
}

/// The clock of the room of the event with this id. It lives as long as the page that watches it.
final roomPlaybackProvider = NotifierProvider.autoDispose
    .family<RoomPlaybackController, RoomPlayback?, String>(
      RoomPlaybackController.new,
    );
