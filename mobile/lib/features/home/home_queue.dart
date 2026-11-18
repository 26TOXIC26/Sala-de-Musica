import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clock/clock.dart';
import '../../data/event_room.dart';
import '../../data/events_controller.dart';
import '../../data/events_repository.dart';
import '../../data/queue_track.dart';
import 'home_view.dart';

class HomeQueue {
  const HomeQueue({required this.room, required this.top});

  final EventRoom room;

  final QueueTrack top;
}

final homeQueueProvider = FutureProvider.autoDispose<HomeQueue?>((ref) async {
  final data = await ref.watch(eventsProvider.future);
  final now = ref.watch(clockProvider)();
  final room = HomeView(events: data.events, now: now).busiest;
  if (room == null) return null;
  final queue = await ref.watch(eventsRepositoryProvider).fetchQueue(room.id);
  if (queue.isEmpty) return null;
  return HomeQueue(room: room, top: queue.first);
}, retry: (retryCount, error) => null);
