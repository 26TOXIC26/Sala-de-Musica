import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clock/clock.dart';
import '../../data/event_room.dart';
import '../../data/events_controller.dart';
import '../../data/events_repository.dart';
import '../../data/queue_track.dart';
import 'home_view.dart';

/// The song that leads the queue of the busiest live room, for the card *Community Queue In
/// Play* of the Home page.
class HomeQueue {
  const HomeQueue({required this.room, required this.top});

  final EventRoom room;

  /// The first song of `GET events/{id}/queue/` (the backend ranks it: the highest score
  /// first).
  final QueueTrack top;
}

/// The busiest live room ([HomeView.busiest]) and the song that leads its queue, or `null`
/// when no room is live, no live room has a song, or its queue is empty. It follows the
/// rooms of [eventsProvider] (a new list asks the queue again) and is dropped when the Home
/// page is closed. `retry: null`: a problem is not tried again by itself (the page hides the
/// card).
final homeQueueProvider = FutureProvider.autoDispose<HomeQueue?>((ref) async {
  final data = await ref.watch(eventsProvider.future);
  final now = ref.watch(clockProvider)();
  final room = HomeView(events: data.events, now: now).busiest;
  if (room == null) return null;
  final queue = await ref.watch(eventsRepositoryProvider).fetchQueue(room.id);
  if (queue.isEmpty) return null;
  return HomeQueue(room: room, top: queue.first);
}, retry: (retryCount, error) => null);
