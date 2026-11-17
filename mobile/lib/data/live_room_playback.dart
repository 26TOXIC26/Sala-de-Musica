import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/audio/audio_engine.dart';
import '../core/clock/clock.dart';
import 'live_room_controller.dart';
import 'player_controller.dart';
import 'queue_track.dart';

/// What plays in a live room:
/// - When the room is loaded for the first time, the top-voted song starts (if it has a preview).
/// - When another song takes the first place while the top song plays, the new top song takes
///   its place in the player (the phone follows the queue).
/// - **When a track finishes playing, the next highest-voted track in the queue takes its turn
///   to be played automatically**, creating a continuous music chain as required by the subject.
///   If it reaches the end of the queue, it wraps around to the top of the queue.
/// - If the user explicitly pauses the preview, it stays paused.
/// - Leaving the room stops auto-advancing, but keeps the currently playing song in the global player.
class LiveRoomPlayback extends Notifier<void> {
  LiveRoomPlayback(this.eventId);

  final String eventId;

  @override
  void build() {
    // Has a queue arrived already? The first one starts the music.
    var seen = false;
    // The Deezer id of the top (highest-voted) song of the queue.
    String? queueLeaderTrackId;
    // The id of the track that last completed, avoiding duplicate completion events for the same play.
    String? lastCompletedTrackId;

    void look(AsyncValue<LiveRoomState> room) {
      final state = room.value;
      if (state == null) return;

      final now = ref.read(clockProvider)();
      final isUpcoming =
          state.event.windowStart != null &&
          now.isBefore(state.event.windowStart!);
      if (isUpcoming) {
        // Room hasn't started yet: UPCOMING rooms shouldn't play any music.
        final playerState = ref.read(playerControllerProvider);
        if (playerState.status == PlayStatus.playing ||
            playerState.status == PlayStatus.loading) {
          ref.read(playerControllerProvider.notifier).pause();
        }
        return;
      }
      if (state.event.hasEnded(now)) {
        return;
      }

      final queue = state.queue;
      final top = queue.isEmpty ? null : queue.first;
      final player = ref.read(playerControllerProvider.notifier);
      if (!seen) {
        seen = true;
        queueLeaderTrackId = top?.trackId;
        if (top != null && top.previewUrl != null) {
          player.ensurePlaying(top.toTrack());
        }
        return;
      }
      if (top?.trackId == queueLeaderTrackId) return;
      final beforeLeader = queueLeaderTrackId;
      queueLeaderTrackId = top?.trackId;
      final currentPlay = ref.read(playerControllerProvider);
      // If the song that was playing was the old leader, and a new song takes #1 spot:
      final followsTheTop =
          beforeLeader != null &&
          currentPlay.track?.id == beforeLeader &&
          (currentPlay.status == PlayStatus.playing ||
              currentPlay.status == PlayStatus.loading);
      if (followsTheTop && top != null && top.previewUrl != null) {
        player.ensurePlaying(top.toTrack());
      }
    }

    /// Plays the next highest-voted song in the queue when a track finishes.
    Future<void> playNext() async {
      final roomState = ref.read(liveRoomProvider(eventId)).value;
      if (roomState == null) return;
      final now = ref.read(clockProvider)();
      if (roomState.event.windowStart != null &&
          now.isBefore(roomState.event.windowStart!)) {
        return;
      }
      if (roomState.event.hasEnded(now)) {
        return;
      }
      final queue = roomState.queue;
      debugPrint(
        'LiveRoomPlayback: playNext() called. queue size: ${queue.length}',
      );
      if (queue.isEmpty || queue.length <= 1) return;

      final current = ref.read(playerControllerProvider).track;
      final currentId = current?.id;
      final finishedTrackId = lastCompletedTrackId ?? currentId;
      debugPrint(
        'LiveRoomPlayback: current track: ${current?.title} ($currentId), finished: $finishedTrackId',
      );

      // Find where the finished track is in the ranked queue.
      final currentIndex = finishedTrackId == null
          ? -1
          : queue.indexWhere(
              (q) => q.trackId == finishedTrackId || q.id == finishedTrackId,
            );
      debugPrint('LiveRoomPlayback: currentIndex in queue: $currentIndex');

      // Look for candidates to play in order: tracks after currentIndex, then wrap around.
      final candidates = <QueueTrack>[];
      if (currentIndex != -1 && currentIndex + 1 < queue.length) {
        candidates.addAll(queue.sublist(currentIndex + 1));
      }
      final wrapLimit = currentIndex == -1 ? queue.length : currentIndex;
      candidates.addAll(queue.take(wrapLimit));

      for (final candidate in candidates) {
        if (candidate.previewUrl == null || candidate.previewUrl!.isEmpty) {
          continue;
        }

        final player = ref.read(playerControllerProvider.notifier);
        var ok = await player.ensurePlaying(candidate.toTrack());
        if (!ok && ref.mounted) {
          // If loading failed (e.g. preview URL had an expired token), refresh the queue and retry.
          debugPrint(
            'LiveRoomPlayback: preview failed for ${candidate.title}, refreshing queue via catchUp()...',
          );
          try {
            await ref.read(liveRoomProvider(eventId).notifier).catchUp();
            final freshState = ref.read(liveRoomProvider(eventId)).value;
            final freshTrack = freshState?.queue.firstWhere(
              (q) => q.trackId == candidate.trackId || q.id == candidate.id,
              orElse: () => candidate,
            );
            if (freshTrack != null &&
                freshTrack.previewUrl != null &&
                freshTrack.previewUrl!.isNotEmpty &&
                ref.mounted) {
              ok = await player.ensurePlaying(freshTrack.toTrack());
            }
          } catch (e) {
            debugPrint('LiveRoomPlayback: catchUp error: $e');
          }
        }

        if (ok) {
          debugPrint(
            'LiveRoomPlayback: now playing next track: ${candidate.title}',
          );
          break;
        }
      }
    }

    // Listen to queue updates from the live room socket/controller.
    ref.listen(liveRoomProvider(eventId), (previous, room) => look(room));

    // Listen to audio engine completion: when a song reaches the end, play the next track.
    final engine = ref.watch(audioEngineProvider);
    final engineSubscription = engine.state.listen((engineState) {
      debugPrint(
        'LiveRoomPlayback: engine state: ${engineState.processing}, playing: ${engineState.playing}',
      );
      if (engineState.processing == EngineProcessing.completed) {
        final current = ref.read(playerControllerProvider).track;
        debugPrint(
          'LiveRoomPlayback: track completed: ${current?.title} (${current?.id}), lastCompleted: $lastCompletedTrackId',
        );
        if (current == null || current.id == lastCompletedTrackId) return;
        lastCompletedTrackId = current.id;
        scheduleMicrotask(() {
          if (ref.mounted) {
            playNext();
          }
        });
      } else if (engineState.playing) {
        lastCompletedTrackId = null;
      }
    });
    ref.onDispose(engineSubscription.cancel);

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
