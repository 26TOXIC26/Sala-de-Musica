import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'live_room_controller.dart';
import 'player_controller.dart';

/// What plays in a live room, by decision D1 of the plan: **every phone plays the 30 second
/// preview of the top song of the queue, alone** (not in sync with the others).
///
/// - When the room is loaded for the first time, the top song starts (if it has a preview).
///   It starts only then: a *Try again*, or a song that comes into an empty room later,
///   does not start music that the user did not ask for.
/// - When another song takes the first place **while the top song plays** (or is being
///   fetched), the new top song takes its place in the player: the phone follows the queue.
///   A preview that the user paused, one that ended, or a song of the track search that
///   plays, is left alone: only a preview of the *old top song* that is on is replaced.
/// - Leaving the room does not stop the preview: the player is the one of the whole app
///   (the mini player shows it, and it can be paused there).
///
/// A page watches [liveRoomPlaybackProvider] to start this; it does nothing else. A preview
/// that cannot be played sets `problem` in the player, and the page tells it.
class LiveRoomPlayback extends Notifier<void> {
  LiveRoomPlayback(this.eventId);

  final String eventId;

  @override
  void build() {
    // Has a queue arrived already? The first one starts the music.
    var seen = false;
    // The Deezer id of the top song of the last queue that was seen.
    String? topId;

    void look(AsyncValue<LiveRoomState> room) {
      final queue = room.value?.queue;
      if (queue == null) return;
      final top = queue.isEmpty ? null : queue.first;
      final player = ref.read(playerControllerProvider.notifier);
      if (!seen) {
        seen = true;
        topId = top?.trackId;
        if (top != null && top.previewUrl != null) {
          player.ensurePlaying(top.toTrack());
        }
        return;
      }
      if (top?.trackId == topId) return;
      final before = topId;
      topId = top?.trackId;
      final now = ref.read(playerControllerProvider);
      final followsTheTop =
          before != null &&
          now.track?.id == before &&
          (now.status == PlayStatus.playing ||
              now.status == PlayStatus.loading);
      if (followsTheTop && top != null && top.previewUrl != null) {
        player.ensurePlaying(top.toTrack());
      }
    }

    ref.listen(liveRoomProvider(eventId), (previous, room) => look(room));
    // The room may be loaded already (somebody else holds it): look at it once, just after
    // this build. A provider must not change another one while it is built, so this is not
    // `fireImmediately`. Looking twice at the same queue changes nothing.
    scheduleMicrotask(() {
      if (ref.mounted) look(ref.read(liveRoomProvider(eventId)));
    });
  }
}

/// What plays in the room of the event with this id. It lives as long as the page that
/// watches it.
final liveRoomPlaybackProvider = NotifierProvider.autoDispose
    .family<LiveRoomPlayback, void, String>(LiveRoomPlayback.new);
