import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_controller.dart';
import 'event_room.dart';
import 'events_repository.dart';
import 'offline_sync.dart';

class EventsData {
  const EventsData({
    required this.events,
    required this.invitations,
    this.declined = const {},
    this.accepted = const {},
  });

  final List<EventRoom> events;

  final List<EventRoom> invitations;

  final Set<String> declined;

  final Set<String> accepted;

  List<EventRoom> get pendingInvitations => invitations
      .where((e) => !declined.contains(e.id) && !accepted.contains(e.id))
      .toList();

  EventsData withDeclined(String id) {
    return EventsData(
      events: events,
      invitations: invitations,
      declined: {...declined, id},
      accepted: accepted.difference({id}),
    );
  }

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

class EventsController extends AsyncNotifier<EventsData> {
  int _builds = 0;

  @override
  Future<EventsData> build() {
    _builds++;
    ref.watch(
      authControllerProvider.select((session) => session.value != null),
    );
    ref.listen(offlineSyncProvider.select((sync) => sync.epoch), (_, _) {
      unawaited(refresh());
    });
    return _load(ref.watch(eventsRepositoryProvider), const {}, const {});
  }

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

  Future<void> accept(String eventId) async {
    final data = state.value;
    if (data != null) {
      state = AsyncData(data.withAccepted(eventId));
    }
    try {
      await ref.read(eventsRepositoryProvider).acceptInvite(eventId);
    } catch (_) {}
  }

  void decline(String eventId) {
    final data = state.value;
    if (data == null) return;
    state = AsyncData(data.withDeclined(eventId));
  }

  Future<void> reload() async {
    final build = _builds;
    final repository = ref.read(eventsRepositoryProvider);
    final declined = state.value?.declined ?? const <String>{};
    final accepted = state.value?.accepted ?? const <String>{};
    state = const AsyncLoading();
    final result = await AsyncValue.guard(
      () => _load(repository, declined, accepted),
    );
    if (!ref.mounted || build != _builds) return;
    state = result;
  }
}

final eventsProvider = AsyncNotifierProvider<EventsController, EventsData>(
  EventsController.new,
  retry: (retryCount, error) => null,
);
