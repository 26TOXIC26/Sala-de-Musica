import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_controller.dart';
import 'event_room.dart';
import 'events_repository.dart';
import 'offline_sync.dart';

/// What the Events tab shows: the events of the user, the invitations, and the
/// invitations that the user declined or accepted.
class EventsData {
  const EventsData({
    required this.events,
    required this.invitations,
    this.declined = const {},
    this.accepted = const {},
  });

  /// `GET events/`: every event that the user can see (it has the invited ones too).
  final List<EventRoom> events;

  /// `GET events/invitations/`: the events that the user is invited to.
  final List<EventRoom> invitations;

  /// The ids of the invitations that the user declined.
  final Set<String> declined;

  /// The ids of the invitations that the user accepted.
  final Set<String> accepted;

  /// Invitations that are neither declined nor accepted yet.
  List<EventRoom> get pendingInvitations => invitations
      .where((e) => !declined.contains(e.id) && !accepted.contains(e.id))
      .toList();

  /// The same data, with the invitation [id] declined.
  EventsData withDeclined(String id) {
    return EventsData(
      events: events,
      invitations: invitations,
      declined: {...declined, id},
      accepted: accepted.difference({id}),
    );
  }

  /// The same data, with the invitation [id] accepted.
  EventsData withAccepted(String id) {
    return EventsData(
      events: events
          .map(
            (e) => e.id == id
                ? EventRoom(
                    id: e.id,
                    title: e.title,
                    description: e.description,
                    creatorId: e.creatorId,
                    creatorName: e.creatorName,
                    creatorAvatarUrl: e.creatorAvatarUrl,
                    isPublic: e.isPublic,
                    requiresInviteLicense: e.requiresInviteLicense,
                    requiresGeoTimeLicense: e.requiresGeoTimeLicense,
                    latitude: e.latitude,
                    longitude: e.longitude,
                    radiusMeters: e.radiusMeters,
                    windowStart: e.windowStart,
                    windowEnd: e.windowEnd,
                    tracksCount: e.tracksCount,
                    createdAt: e.createdAt,
                    isInvited: true,
                    isAccepted: true,
                    canVote: true,
                  )
                : e,
          )
          .toList(),
      invitations: invitations,
      declined: declined.difference({id}),
      accepted: {...accepted, id},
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
    // The phone came back to the server (bonus VI.4): the lists may be a saved copy, so they
    // are read again, without a spinner.
    ref.listen(offlineSyncProvider.select((sync) => sync.epoch), (_, _) {
      unawaited(refresh());
    });
    // The address of the server can change in Settings: the repository follows.
    return _load(ref.watch(eventsRepositoryProvider), const {}, const {});
  }

  /// Reads the events again **without a spinner** (the phone is back online: the lists may be
  /// a saved copy). The invitations that were declined or accepted stay so. When the server
  /// cannot be reached the lists stay as they are.
  Future<void> refresh() async {
    final build = _builds;
    final repository = ref.read(eventsRepositoryProvider);
    final declined = state.value?.declined ?? const <String>{};
    final accepted = state.value?.accepted ?? const <String>{};
    final fresh = await AsyncValue.guard(
      () => _load(repository, declined, accepted),
    );
    if (!ref.mounted || build != _builds || !fresh.hasValue) return;
    state = fresh;
  }

  Future<EventsData> _load(
    EventsRepository repository,
    Set<String> declined,
    Set<String> accepted,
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
      accepted: accepted,
    );
  }

  /// *Accept*: the invitation is marked as accepted and voting is allowed.
  Future<void> accept(String eventId) async {
    final data = state.value;
    if (data != null) {
      state = AsyncData(data.withAccepted(eventId));
    }
    try {
      await ref.read(eventsRepositoryProvider).acceptInvite(eventId);
    } catch (_) {}
  }

  /// *Decline*: the invitation goes away from the list.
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
    final accepted = state.value?.accepted ?? const <String>{};
    state = const AsyncLoading();
    final result = await AsyncValue.guard(
      () => _load(repository, declined, accepted),
    );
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
