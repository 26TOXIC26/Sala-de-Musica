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

  final bool isPublic;

  final bool requiresInviteLicense;
  final bool requiresGeoTimeLicense;

  final double? latitude;
  final double? longitude;

  final double? radiusMeters;

  final DateTime start;
  final DateTime end;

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
