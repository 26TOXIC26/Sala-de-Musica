import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_controller.dart';
import 'event_room.dart';
import 'events_repository.dart';

/// What the Events tab shows: the events of the user, the invitations, and the
/// invitations that the user declined.
class EventsData {
  const EventsData({
    required this.events,
    required this.invitations,
    this.declined = const {},
  });

  /// `GET events/`: every event that the user can see (it has the invited ones too).
  final List<EventRoom> events;

  /// `GET events/invitations/`: the events that the user is invited to.
  final List<EventRoom> invitations;

  /// The ids of the invitations that the user declined. The backend has no *decline*
  /// (gap G12), so *Decline* only hides the event on this phone, until the app is
  /// closed.
  final Set<String> declined;

  /// The same data, with the invitation [id] declined.
  EventsData withDeclined(String id) {
    return EventsData(
      events: events,
      invitations: invitations,
      declined: {...declined, id},
    );
  }
}

/// The events of the user, as [EventsData]: loaded the first time that somebody asks,
/// kept in memory, and loaded again by *Try again* ([reload]) and when who is logged
/// in changes. Like the profile, the state is an `AsyncValue`.
class EventsController extends AsyncNotifier<EventsData> {
  /// How many times [build] ran (see `MyProfileController._builds`: an answer that
  /// comes late for the first user must not reach the second one).
  int _builds = 0;

  @override
  Future<EventsData> build() {
    _builds++;
    // Only *who is logged in* matters: a renewed token must not load the events
    // again, but a log out and a new log in must (the private events of the first
    // user must never be shown to the second one).
    ref.watch(
      authControllerProvider.select((session) => session.value != null),
    );
    // The address of the server can change in Settings: the repository follows.
    return _load(ref.watch(eventsRepositoryProvider), const {});
  }

  Future<EventsData> _load(
    EventsRepository repository,
    Set<String> declined,
  ) async {
    // `Future.wait` throws the first problem as it is (an `ApiException`).
    final lists = await Future.wait([
      repository.fetchEvents(),
      repository.fetchInvitations(),
    ]);
    return EventsData(
      events: lists[0],
      invitations: lists[1],
      declined: declined,
    );
  }

  /// *Decline*: the invitation goes away from the list (on this phone only).
  void decline(String eventId) {
    final data = state.value;
    if (data == null) return;
    state = AsyncData(data.withDeclined(eventId));
  }

  /// Loads the events again (the button *Try again*). The invitations that were
  /// declined stay declined.
  Future<void> reload() async {
    final build = _builds;
    final repository = ref.read(eventsRepositoryProvider);
    final declined = state.value?.declined ?? const <String>{};
    state = const AsyncLoading();
    final result = await AsyncValue.guard(() => _load(repository, declined));
    // The user may have logged out while we waited.
    if (!ref.mounted || build != _builds) return;
    state = result;
  }
}

/// The events of the user, for a page to watch (`ref.watch(eventsProvider)`).
/// `retry: null` as for the profile: the user sees the problem at once.
final eventsProvider = AsyncNotifierProvider<EventsController, EventsData>(
  EventsController.new,
  retry: (retryCount, error) => null,
);
