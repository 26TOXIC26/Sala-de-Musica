import '../core/location/distance.dart';

/// One event room, as `GET events/` and `GET events/invitations/` give it.
///
/// An event has a host, a name, a description, a place (the venue and the radius in
/// which people can vote), a time window, and the number of tracks in its queue. It
/// has **no picture**, no number of listeners and no status: the app works out
/// *live*, *starts soon* and *ended* from the time window ([isLive], [startsSoon],
/// [hasEnded]).
class EventRoom {
  const EventRoom({
    required this.id,
    required this.title,
    this.description = '',
    required this.creatorId,
    required this.creatorName,
    this.creatorAvatarUrl,
    this.creatorPremium = false,
    required this.isPublic,
    this.requiresInviteLicense = false,
    this.requiresGeoTimeLicense = false,
    this.latitude,
    this.longitude,
    this.radiusMeters,
    this.windowStart,
    this.windowEnd,
    this.tracksCount = 0,
    this.createdAt,
    this.isInvited = false,
    this.isAccepted = false,
    this.canVote = true,
  });

  final String id;
  final String title;
  final String description;

  /// The id and the name of the host, and the address of their photo (`null`: none).
  final String creatorId;
  final String creatorName;
  final String? creatorAvatarUrl;

  /// `true` when the host is on the Premium offer (bonus VI.3): the ring around their picture.
  final bool creatorPremium;

  /// `true`: anybody can find the event. `false`: only the host and the people who
  /// are invited can see it.
  final bool isPublic;

  /// The license *only invited users can vote*.
  final bool requiresInviteLicense;

  /// The license *only people in the venue, in the time window, can vote*.
  final bool requiresGeoTimeLicense;

  /// The venue, or `null` when the event has none.
  final double? latitude;
  final double? longitude;

  /// How far from the venue a person may vote, in meters.
  final double? radiusMeters;

  /// The time window of the event. `null` is "no limit on this side": an event with
  /// no window at all is always open.
  final DateTime? windowStart;
  final DateTime? windowEnd;

  /// The number of tracks in the queue.
  final int tracksCount;

  final DateTime? createdAt;

  /// `true`: this user is invited to this event.
  final bool isInvited;

  /// `true`: this user was invited and accepted the invitation.
  final bool isAccepted;

  /// `true`: this user is allowed to vote in this event.
  final bool canVote;

  /// `true`: voting or access is limited to invited users only (either private room or invite license).
  bool get isInviteOnly => !isPublic || requiresInviteLicense;

  /// The venue as a point, or `null` when the event has no venue.
  GeoPoint? get location {
    final lat = latitude;
    final lng = longitude;
    return lat == null || lng == null ? null : GeoPoint(lat, lng);
  }

  /// Is [now] inside the time window? (Plan 5.2: *Live* means now is between the
  /// start and the end; no window means always open.)
  bool isLive(DateTime now) {
    final start = windowStart;
    final end = windowEnd;
    if (start != null && now.isBefore(start)) return false;
    if (end != null && now.isAfter(end)) return false;
    return true;
  }

  /// Is the window over?
  bool hasEnded(DateTime now) {
    final end = windowEnd;
    return end != null && now.isAfter(end);
  }

  /// Does the event start in the next [within] (60 minutes by default)? An event
  /// that has started already, or that has no start, does not *start soon*.
  bool startsSoon(
    DateTime now, {
    Duration within = const Duration(minutes: 60),
  }) {
    final start = windowStart;
    if (start == null || !start.isAfter(now)) return false;
    return start.difference(now) <= within;
  }

  /// Reads one row of the answer. Gives `null` when the row has no id. The values
  /// are read with care: a name that is not written is *Untitled event* or
  /// *Someone*, a number or a date of the wrong type is ignored.
  static EventRoom? fromAnswer(Object? body) {
    if (body is! Map) return null;
    final id = _text(body['id']).trim();
    if (id.isEmpty) return null;
    final title = _text(body['title']).trim();
    final host = _text(body['creator_name']).trim();
    return EventRoom(
      id: id,
      title: title.isEmpty ? 'Untitled event' : title,
      description: _text(body['description']).trim(),
      creatorId: _text(body['creator']).trim(),
      creatorName: host.isEmpty ? 'Someone' : host,
      creatorAvatarUrl: _address(body['creator_avatar']),
      creatorPremium: body['creator_is_premium'] == true,
      isPublic: body['is_public'] != false,
      requiresInviteLicense: body['requires_invite_license'] == true,
      requiresGeoTimeLicense: body['requires_geo_time_license'] == true,
      latitude: _number(body['geo_latitude']),
      longitude: _number(body['geo_longitude']),
      radiusMeters: _number(body['geo_radius_meters']),
      windowStart: _date(body['time_window_start']),
      windowEnd: _date(body['time_window_end']),
      tracksCount: _number(body['tracks_count'])?.toInt() ?? 0,
      createdAt: _date(body['created_at']),
      isInvited: body['is_invited'] == true,
      isAccepted: body['is_accepted'] == true,
      canVote: body['can_vote'] != false,
    );
  }
}

String _text(Object? value) => value is String ? value : '';

/// A web address, or `null` when it is missing or empty.
String? _address(Object? value) {
  final text = _text(value).trim();
  return text.isEmpty ? null : text;
}

double? _number(Object? value) => value is num ? value.toDouble() : null;

DateTime? _date(Object? value) {
  return value is String ? DateTime.tryParse(value) : null;
}
