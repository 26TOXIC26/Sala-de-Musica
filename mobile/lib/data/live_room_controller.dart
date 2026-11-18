import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_exception.dart';
import '../core/location/distance.dart';
import '../core/location/location_service.dart';
import 'auth_controller.dart';
import 'event_room.dart';
import 'events_repository.dart';
import 'queue_track.dart';
import 'track.dart';

class LiveRoomState {
  const LiveRoomState({required this.event, required this.queue});

  final EventRoom event;

  final List<QueueTrack> queue;
}

List<QueueTrack> rankQueue(List<QueueTrack> queue) {
  final indexed = [for (var i = 0; i < queue.length; i++) (i, queue[i])];
  indexed.sort((a, b) {
    final byScore = b.$2.score.compareTo(a.$2.score);
    if (byScore != 0) return byScore;
    final first = a.$2.addedAt;
    final second = b.$2.addedAt;
    if (first != null && second != null) {
      final byTime = first.compareTo(second);
      if (byTime != 0) return byTime;
    }
    return a.$1.compareTo(b.$1);
  });
  return [for (final entry in indexed) entry.$2];
}

enum SuggestOutcome { added, alreadyQueued }

const String _alreadyQueuedWords = 'already in the queue';

class LiveRoomController extends AsyncNotifier<LiveRoomState> {
  LiveRoomController(this.eventId);

  final String eventId;

  int _builds = 0;

  int _loads = 0;

  @override
  Future<LiveRoomState> build() {
    _builds++;
    _loads++;
    ref.watch(
      authControllerProvider.select((session) => session.value != null),
    );
    return _load(ref.watch(eventsRepositoryProvider));
  }

  Future<LiveRoomState> _load(EventsRepository repository) async {
    final results = await Future.wait<Object>([
      repository.fetchEvent(eventId),
      repository.fetchQueue(eventId),
    ]);
    return LiveRoomState(
      event: results[0] as EventRoom,
      queue: results[1] as List<QueueTrack>,
    );
  }

  final Set<String> _voting = {};

  void _change(String rowId, QueueTrack Function(QueueTrack) change) {
    final current = state.value;
    if (current == null || !current.queue.any((t) => t.id == rowId)) return;
    state = AsyncData(
      LiveRoomState(
        event: current.event,
        queue: rankQueue([
          for (final track in current.queue)
            if (track.id == rowId) change(track) else track,
        ]),
      ),
    );
  }

  Future<String?> vote(String rowId) async {
    final current = state.value;
    if (current == null || _voting.contains(rowId)) return null;
    final index = current.queue.indexWhere((t) => t.id == rowId);
    if (index < 0) return null;
    _voting.add(rowId);
    final load = _loads;
    try {
      GeoPoint? position;
      if (current.event.requiresGeoTimeLicense) {
        position = await ref.read(locationServiceProvider).currentPosition();
        if (!ref.mounted || load != _loads) return null;
      }
      final before = state.value?.queue.firstWhere(
        (t) => t.id == rowId,
        orElse: () => current.queue[index],
      );
      if (before == null) return null;
      final nextVote = before.myVote == 1 ? 0 : 1;
      final change = nextVote - before.myVote;
      _change(
        rowId,
        (t) => t.withVote(score: t.score + change, myVote: nextVote),
      );
      try {
        final result = await ref
            .read(eventsRepositoryProvider)
            .vote(eventId, rowId, position: position);
        if (!ref.mounted || load != _loads) return null;
        _change(
          rowId,
          (t) => t.withVote(score: result.newScore, myVote: result.myVote),
        );
      } catch (error) {
        if (!ref.mounted || load != _loads) return null;
        _change(
          rowId,
          (t) => t.withVote(score: t.score - change, myVote: before.myVote),
        );
        return ApiException.from(error).message;
      }
      return null;
    } on LocationException catch (problem) {
      return problem.message;
    } finally {
      _voting.remove(rowId);
    }
  }

  Future<SuggestOutcome> suggest(Track track) async {
    final load = _loads;
    final QueueTrack row;
    try {
      row = await ref
          .read(eventsRepositoryProvider)
          .suggestTrack(eventId, track);
    } catch (error) {
      final problem = ApiException.from(error);
      if (problem.kind == ApiErrorKind.invalid &&
          problem.message.contains(_alreadyQueuedWords)) {
        return SuggestOutcome.alreadyQueued;
      }
      rethrow;
    }
    if (!ref.mounted || load != _loads) return SuggestOutcome.added;
    final current = state.value;
    if (current != null && !current.queue.any((t) => t.id == row.id)) {
      state = AsyncData(
        LiveRoomState(
          event: current.event,
          queue: rankQueue([...current.queue, row]),
        ),
      );
    }
    return SuggestOutcome.added;
  }

  void _replaceQueue(List<QueueTrack> incoming, {required bool keepMyVotes}) {
    final current = state.value;
    if (current == null) return;
    final onScreen = {for (final track in current.queue) track.id: track};
    state = AsyncData(
      LiveRoomState(
        event: current.event,
        queue: rankQueue([
          for (final row in incoming)
            if (_voting.contains(row.id) && onScreen.containsKey(row.id))
              onScreen[row.id]!
            else if (keepMyVotes)
              row.withVote(
                score: row.score,
                myVote: onScreen[row.id]?.myVote ?? 0,
              )
            else
              row,
        ]),
      ),
    );
  }

  void applyQueue(List<QueueTrack> queue) =>
      _replaceQueue(queue, keepMyVotes: true);

  Future<void> catchUp() async {
    final load = _loads;
    final List<QueueTrack> queue;
    try {
      queue = await ref.read(eventsRepositoryProvider).fetchQueue(eventId);
    } catch (error, stackTrace) {
      if (ref.mounted &&
          load == _loads &&
          ApiException.from(error).kind == ApiErrorKind.notFound) {
        state = AsyncError(error, stackTrace);
      }
      rethrow;
    }
    if (!ref.mounted || load != _loads) return;
    _replaceQueue(queue, keepMyVotes: false);
  }

  Future<void> reload() async {
    _loads++;
    final build = _builds;
    final repository = ref.read(eventsRepositoryProvider);
    state = const AsyncLoading();
    final result = await AsyncValue.guard(() => _load(repository));
    if (!ref.mounted || build != _builds) return;
    state = result;
  }
}

final liveRoomProvider = AsyncNotifierProvider.autoDispose
    .family<LiveRoomController, LiveRoomState, String>(
      LiveRoomController.new,
      retry: (retryCount, error) => null,
    );
