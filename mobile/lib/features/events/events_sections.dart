import '../../core/location/distance.dart';
import '../../data/event_room.dart';
import '../../data/events_controller.dart';
import 'event_filter_bar.dart';

const nearbyMeters = 2000.0;

class EventsQuery {
  const EventsQuery({
    required this.filters,
    required this.search,
    required this.now,
    this.position,
  });

  final Set<EventFilter> filters;
  final String search;
  final DateTime now;

  final GeoPoint? position;
}

class EventsSections {
  const EventsSections({
    this.live,
    this.liveDistance,
    this.invitations = const [],
    this.popular = const [],
  });

  final EventRoom? live;

  final double? liveDistance;

  final List<EventRoom> invitations;

  final List<EventRoom> popular;

  bool get isEmpty => live == null && invitations.isEmpty && popular.isEmpty;
}

bool matchesSearch(EventRoom event, String search) {
  final wanted = search.trim().toLowerCase();
  if (wanted.isEmpty) return true;
  return event.title.toLowerCase().contains(wanted) ||
      event.description.toLowerCase().contains(wanted) ||
      event.creatorName.toLowerCase().contains(wanted);
}

bool matchesFilters(EventRoom event, EventsQuery query) {
  final filters = query.filters;
  final now = query.now;

  final live = filters.contains(EventFilter.liveNow);
  final soon = filters.contains(EventFilter.startingSoon);
  if ((live || soon) &&
      !((live && event.isLive(now)) || (soon && event.startsSoon(now)))) {
    return false;
  }

  if (filters.contains(EventFilter.nearby)) {
    final position = query.position;
    final venue = event.location;
    if (position == null || venue == null) return false;
    if (position.distanceTo(venue) > nearbyMeters) return false;
  }

  final public = filters.contains(EventFilter.public);
  final inviteOnly = filters.contains(EventFilter.inviteOnly);
  if (public != inviteOnly) {
    if (public && event.isInviteOnly) return false;
    if (inviteOnly && !event.isInviteOnly) return false;
  }
  return true;
}

EventsSections buildSections(EventsData data, EventsQuery query) {
  final now = query.now;
  final pendingInvitedIds = {
    for (final invitation in data.pendingInvitations) invitation.id,
  };
  final hideFromVisible = {...pendingInvitedIds, ...data.declined};

  final invitations = [
    for (final invitation in data.pendingInvitations)
      if (!invitation.hasEnded(now) && matchesSearch(invitation, query.search))
        invitation,
  ];

  final visible = [
    for (final event in data.events)
      if (!hideFromVisible.contains(event.id) &&
          !event.hasEnded(now) &&
          matchesSearch(event, query.search) &&
          matchesFilters(event, query))
        event,
  ];

  EventRoom? live;
  double? liveDistance;
  final position = query.position;
  if (position != null) {
    for (final event in visible) {
      final venue = event.location;
      if (venue == null || !event.isLive(now)) continue;
      final distance = position.distanceTo(venue);
      if (liveDistance == null || distance < liveDistance) {
        live = event;
        liveDistance = distance;
      }
    }
  }

  final popular = [
    for (final event in visible)
      if (event.id != live?.id) event,
  ]..sort(_longestQueueFirst);

  return EventsSections(
    live: live,
    liveDistance: liveDistance,
    invitations: invitations,
    popular: popular,
  );
}

int _longestQueueFirst(EventRoom a, EventRoom b) {
  final byTracks = b.tracksCount.compareTo(a.tracksCount);
  if (byTracks != 0) return byTracks;
  final aTime = a.createdAt;
  final bTime = b.createdAt;
  if (aTime == null && bTime == null) return 0;
  if (aTime == null) return 1;
  if (bTime == null) return -1;
  return bTime.compareTo(aTime);
}
