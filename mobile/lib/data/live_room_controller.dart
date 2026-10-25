import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_exception.dart';
import '../core/location/distance.dart';
import '../core/location/location_service.dart';
import 'auth_controller.dart';
import 'event_room.dart';
import 'events_repository.dart';
import 'queue_track.dart';
import 'track.dart';

/// What the live room shows: the event and its ranked queue.
class LiveRoomState {
  const LiveRoomState({required this.event, required this.queue});

  final EventRoom event;

  /// The songs, the highest score first (the order of the backend).
  final List<QueueTrack> queue;
}

/// The queue in the order of the backend: the highest score first, and for the same score
/// the song that was added first (the backend does the same). Two songs that cannot be
/// told apart stay in the order that they had.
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

/// What happened when the user suggested a song.
enum SuggestOutcome {
  /// The song is in the queue now.
  added,

  /// The backend says that the song was already in the queue (somebody suggested it
  /// first): nothing was added, and the user can vote for it.
  alreadyQueued,
}

/// The sentence of the backend for a song that is already in the queue (*Track is
/// already in the queue. You can upvote it!*, a 400). The backend sends no code for it,
/// so the words are the only way to tell it from another 400.
const String _alreadyQueuedWords = 'already in the queue';

/// The live room of one event: the event and its queue, loaded together when a page asks
/// for them and dropped when the page is closed (the votes of the user are part of the
/// queue, so they must be read again each time). *Try again* is [reload].
class LiveRoomController extends AsyncNotifier<LiveRoomState> {
  LiveRoomController(this.eventId);

  final String eventId;

  /// How many times [build] ran (an answer that comes late for the first user must not
  /// reach the second one; see `EventsController`).
  int _builds = 0;

  /// How many times the room was loaded (by [build] or by [reload]): a vote whose answer
  /// comes after a new load must not be put in the new queue.
  int _loads = 0;

  @override
  Future<LiveRoomState> build() {
    _builds++;
    _loads++;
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

  /// The rows that have a vote on its way (a second tap on the same row waits).
  final Set<String> _voting = {};

  /// Changes one song of the queue and ranks the queue again. Does nothing when the
  /// room is not loaded, or when the song is not in the queue any more.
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

  /// The vote button of the song [rowId]: a vote up, or the vote taken back when the
  /// user already voted up (the backend does the same: the same value again turns the
  /// vote off).
  ///
  /// The score changes **at once**, and the answer of the backend (`new_score`,
  /// `my_vote`) is put in its place. When the backend says no, the song goes back to
  /// what it was. A room with the location license needs the position of the user: it
  /// is read here, when the user votes.
  ///
  /// Gives `null` when it worked, or the sentence for the user when it did not (the
  /// sentence of the backend: *You are outside the event perimeter (120m away, max
  /// allowed 50m).*, or the problem with the location). A second tap on a song whose
  /// vote is on its way does nothing.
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

  /// Suggests a song for the queue (`POST events/{id}/tracks/`). The new song shows at
  /// the end of the queue, with 0 votes (the backend also tells the other phones by the
  /// socket; the song is never twice in the list).
  ///
  /// Gives [SuggestOutcome.alreadyQueued] when the backend says that the song is already
  /// there. Any other problem is thrown as an `ApiException`, for the sheet to say (a
  /// private room that the user cannot see, no network...).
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
    // The page may be closed, or the room loaded again, while the backend answered.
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

  /// Puts a queue that came from elsewhere in the room: ranked, and without losing what
  /// only this phone knows.
  ///
  /// - A song that has a vote **on its way** stays as it is (the answer of that vote
  ///   comes soon and is the right one).
  /// - [keepMyVotes]: the socket sends the same queue to everybody, so `my_vote` is 0 in
  ///   it; what the user voted is taken from the queue that is on the screen (a new song
  ///   has no vote). `GET events/{id}/queue/` knows the votes of the user, so a queue
  ///   that comes from it is used as it is.
  ///
  /// Does nothing when the room is not loaded.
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

  /// The queue that the socket of the room sent (`QUEUE_UPDATED`): somebody voted or
  /// suggested a song. It takes the place of the queue on the screen.
  void applyQueue(List<QueueTrack> queue) =>
      _replaceQueue(queue, keepMyVotes: true);

  /// Reads the queue again from the backend, **without** the spinner: after the socket
  /// was lost, the changes of that time were never sent, and this brings them (and the
  /// votes of the user). It throws the problem when the backend does not answer. When
  /// the room is gone (a 404: it was deleted, or the user cannot see it any more) the
  /// room becomes an error, and the page shows the banner.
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

  /// Loads the room again (the button *Try again*).
  Future<void> reload() async {
    _loads++;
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
