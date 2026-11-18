import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_exception.dart';
import 'auth_controller.dart';
import 'events_repository.dart';
import 'room_playback.dart';

class RoomPlaybackController extends Notifier<RoomPlayback?> {
  RoomPlaybackController(this.eventId);

  final String eventId;

  int _asks = 0;

  @override
  RoomPlayback? build() {
    ref.watch(
      authControllerProvider.select((session) => session.value != null),
    );
    scheduleMicrotask(() {
      if (ref.mounted) unawaited(refresh());
    });
    return null;
  }

  void apply(RoomPlayback playback) {
    if (!ref.mounted) return;
    ref.read(serverClockProvider).observe(playback.serverTimeMs);
    final current = state;
    if (current != null && playback.serverTimeMs < current.serverTimeMs) return;
    state = playback;
  }

  void observeServerTime(int serverTimeMs) {
    if (!ref.mounted) return;
    ref.read(serverClockProvider).observe(serverTimeMs);
  }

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

String? roomClockProblemSentence(Object error) {
  switch (ApiException.from(error).kind) {
    case ApiErrorKind.notFound:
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

class RoomClockProblem extends Notifier<String?> {
  RoomClockProblem(this.eventId);

  final String eventId;

  @override
  String? build() => null;

  void tell(String? problem) {
    if (!ref.mounted || state == problem) return;
    state = problem;
  }
}

final roomClockProblemProvider = NotifierProvider.autoDispose
    .family<RoomClockProblem, String?, String>(RoomClockProblem.new);

final roomPlaybackProvider = NotifierProvider.autoDispose
    .family<RoomPlaybackController, RoomPlayback?, String>(
      RoomPlaybackController.new,
    );
