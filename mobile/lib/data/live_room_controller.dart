import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_controller.dart';
import 'event_room.dart';
import 'events_repository.dart';
import 'queue_track.dart';

/// What the live room shows: the event and its ranked queue.
class LiveRoomState {
  const LiveRoomState({required this.event, required this.queue});

  final EventRoom event;

  /// The songs, the highest score first (the order of the backend).
  final List<QueueTrack> queue;
}

/// The live room of one event: the event and its queue, loaded together when a page asks
/// for them and dropped when the page is closed (the votes of the user are part of the
/// queue, so they must be read again each time). *Try again* is [reload].
class LiveRoomController extends AsyncNotifier<LiveRoomState> {
  LiveRoomController(this.eventId);

  final String eventId;

  /// How many times [build] ran (an answer that comes late for the first user must not
  /// reach the second one; see `EventsController`).
  int _builds = 0;

  @override
  Future<LiveRoomState> build() {
    _builds++;
    // Only *who is logged in* matters (a renewed token does not load the room again).
    ref.watch(
      authControllerProvider.select((session) => session.value != null),
    );
    return _load(ref.watch(eventsRepositoryProvider));
  }

  Future<LiveRoomState> _load(EventsRepository repository) async {
    // `Future.wait` throws the first problem as it is (an `ApiException`).
    final results = await Future.wait<Object>([
      repository.fetchEvent(eventId),
      repository.fetchQueue(eventId),
    ]);
    return LiveRoomState(
      event: results[0] as EventRoom,
      queue: results[1] as List<QueueTrack>,
    );
  }

  /// Loads the room again (the button *Try again*).
  Future<void> reload() async {
    final build = _builds;
    final repository = ref.read(eventsRepositoryProvider);
    state = const AsyncLoading();
    final result = await AsyncValue.guard(() => _load(repository));
    // The user may have logged out, or closed the page, while we waited.
    if (!ref.mounted || build != _builds) return;
    state = result;
  }
}

/// The live room of the event with this id, for a page to watch. It is dropped when
/// the page is closed. `retry: null`: the user sees a problem at once.
final liveRoomProvider = AsyncNotifierProvider.autoDispose
    .family<LiveRoomController, LiveRoomState, String>(
      LiveRoomController.new,
      retry: (retryCount, error) => null,
    );
