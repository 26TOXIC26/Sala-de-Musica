import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_exception.dart';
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
  /// moment, a phone that came back, and a message that never came). A problem is put in
  /// [roomClockProblemProvider] (the page tells it once): the room cannot play without its clock, and a
  /// silent room would look broken for no reason. The next try is in the hands of the sync of the room.
  Future<void> refresh() async {
    final number = ++_asks;
    try {
      final playback = await ref
          .read(eventsRepositoryProvider)
          .fetchPlayback(eventId);
      if (!ref.mounted || number != _asks) return;
      ref.read(roomClockProblemProvider(eventId).notifier).tell(null);
      apply(playback);
    } catch (error) {
      if (!ref.mounted || number != _asks) return;
      ref
          .read(roomClockProblemProvider(eventId).notifier)
          .tell(roomClockProblemSentence(error));
    }
  }
}

/// The sentence for a problem with the clock of a room, or `null` when it is not worth telling: a phone
/// with no network is told by the red strip of the app, and a slow answer is only slow.
String? roomClockProblemSentence(Object error) {
  switch (ApiException.from(error).kind) {
    case ApiErrorKind.notFound:
      // The room exists (the page loaded it), so the call itself is not there: an older backend.
      return 'This server does not have the room clock yet (it is an older version: update the backend), '
          'so the room cannot play.';
    case ApiErrorKind.server:
    case ApiErrorKind.unknown:
      return 'The server could not tell what plays in this room. The app will try again.';
    case ApiErrorKind.noNetwork:
    case ApiErrorKind.timeout:
    case ApiErrorKind.unauthorized:
    case ApiErrorKind.forbidden:
    case ApiErrorKind.invalid:
    case ApiErrorKind.conflict:
    case ApiErrorKind.tooManyRequests:
    case ApiErrorKind.emailNotVerified:
      return null;
  }
}

/// What is wrong with the clock of the room of the event with this id (a sentence for the user), or `null`
/// when nothing is. The page watches it and tells it once.
class RoomClockProblem extends Notifier<String?> {
  RoomClockProblem(this.eventId);

  final String eventId;

  @override
  String? build() => null;

  /// The last call to the clock ended with this problem (`null`: it worked).
  void tell(String? problem) {
    if (!ref.mounted || state == problem) return;
    state = problem;
  }
}

final roomClockProblemProvider = NotifierProvider.autoDispose
    .family<RoomClockProblem, String?, String>(RoomClockProblem.new);

/// The clock of the room of the event with this id. It lives as long as the page that watches it.
final roomPlaybackProvider = NotifierProvider.autoDispose
    .family<RoomPlaybackController, RoomPlayback?, String>(
      RoomPlaybackController.new,
    );
