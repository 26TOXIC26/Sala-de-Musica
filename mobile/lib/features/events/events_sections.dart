import '../../core/location/distance.dart';
import '../../data/event_room.dart';
import '../../data/events_controller.dart';
import 'event_filter_bar.dart';

/// How far an event can be and still count as *nearby*, in meters.
const nearbyMeters = 2000.0;

/// What the user asked for on the Events tab: the filters that are on, the text of
/// the search box, the time now, and the position (only when *Nearby* is on).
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

  /// Where the user is. `null` when the user did not turn on *Nearby*.
  final GeoPoint? position;
}

/// The three lists of the Events tab, ready to draw.
class EventsSections {
  const EventsSections({
    this.live,
    this.liveDistance,
    this.invitations = const [],
    this.popular = const [],
  });

  /// The card of *Live Near You*: the closest event that is live now (only when the
  /// position is known), or `null`.
  final EventRoom? live;

  /// How far [live] is, in meters.
  final double? liveDistance;

  /// *Your Invitations*: the invitations that the user did not decline.
  final List<EventRoom> invitations;

  /// *Popular Tonight*: the other events, the longest queue first.
  final List<EventRoom> popular;

  bool get isEmpty => live == null && invitations.isEmpty && popular.isEmpty;
}

/// Does [event] match the text of the search box? The title, the description and the
/// name of the host are searched; the case and the spaces around the text do not
/// count. An empty search matches everything.
bool matchesSearch(EventRoom event, String search) {
  final wanted = search.trim().toLowerCase();
  if (wanted.isEmpty) return true;
  return event.title.toLowerCase().contains(wanted) ||
      event.description.toLowerCase().contains(wanted) ||
      event.creatorName.toLowerCase().contains(wanted);
}

/// Does [event] pass the chips that are on?
///
/// The chips make three groups. Inside a group a chip *adds* events, between the
/// groups they *narrow*: *when* (*Live now* and *Starting soon*), *where*
/// (*Nearby*), and *who* (*Public* and *Invite-only*). So *Live now* with *Starting
/// soon* is "live or about to start", and *Public* with *Invite-only* is "every
/// event"; but *Live now* with *Public* is "live and public". A group with no chip on
/// does not narrow anything.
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

/// Sorts the events of [data] into the three sections for [query].
///
/// An event that is over is never shown. An event with a pending invitation is shown
/// in *Your Invitations*. Declined invitations are hidden. Accepted invitations and
/// visible public/created events are shown in *Live Near You* / *Popular Tonight*.
/// The chips do not hide an invitation (the user may want to answer it); the search does.
EventsSections buildSections(EventsData data, EventsQuery query) {
  final now = query.now;
  final pendingInvitedIds = {for (final invitation in data.pendingInvitations) invitation.id};
  final hideFromVisible = {...pendingInvitedIds, ...data.declined};

  final invitations = [
    for (final invitation in data.pendingInvitations)
      if (!invitation.hasEnded(now) &&
          matchesSearch(invitation, query.search))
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

  // *Live Near You* needs the position: it is the closest event that is live now.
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

/// The longest queue first; the newest event first when the queues are as long.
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
