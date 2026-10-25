/// A new event room, ready to send with `POST events/` (the Create Room flow).
///
/// It holds what the backend wants, with the names of the backend. The form keeps its
/// own draft (`CreateRoomDraft`); this class is what the draft becomes when the user
/// presses *Launch*.
class NewEvent {
  const NewEvent({
    required this.title,
    this.description = '',
    required this.isPublic,
    this.requiresInviteLicense = false,
    this.requiresGeoTimeLicense = false,
    this.latitude,
    this.longitude,
    this.radiusMeters,
    required this.start,
    required this.end,
  });

  final String title;
  final String description;

  /// `true`: anybody can find the event. `false`: only the host and the invited.
  final bool isPublic;

  /// The two licenses: they are separate flags, so the backend accepts both.
  final bool requiresInviteLicense;
  final bool requiresGeoTimeLicense;

  /// The venue, or `null` for an event with no place.
  final double? latitude;
  final double? longitude;

  /// How far from the venue a person may vote, in meters. `null` leaves the default
  /// of the backend (200).
  final double? radiusMeters;

  /// The time window of the event.
  final DateTime start;
  final DateTime end;

  /// The body of `POST events/`. The times are sent in UTC (the backend keeps UTC);
  /// the venue is sent only when there is a whole point (both numbers).
  Map<String, Object?> toJson() {
    final hasPlace = latitude != null && longitude != null;
    return {
      'title': title,
      'description': description,
      'is_public': isPublic,
      'requires_invite_license': requiresInviteLicense,
      'requires_geo_time_license': requiresGeoTimeLicense,
      if (hasPlace) 'geo_latitude': latitude,
      if (hasPlace) 'geo_longitude': longitude,
      if (radiusMeters != null) 'geo_radius_meters': radiusMeters,
      'time_window_start': start.toUtc().toIso8601String(),
      'time_window_end': end.toUtc().toIso8601String(),
    };
  }
}
