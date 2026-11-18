import '../core/location/distance.dart';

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

  final String creatorId;
  final String creatorName;
  final String? creatorAvatarUrl;

  final bool creatorPremium;

  final bool isPublic;

  final bool requiresInviteLicense;

  final bool requiresGeoTimeLicense;

  final double? latitude;
  final double? longitude;

  final double? radiusMeters;

  final DateTime? windowStart;
  final DateTime? windowEnd;

  final int tracksCount;

  final DateTime? createdAt;

  final bool isInvited;

  final bool isAccepted;

  final bool canVote;

  bool get isInviteOnly => !isPublic || requiresInviteLicense;

  GeoPoint? get location {
    final lat = latitude;
    final lng = longitude;
    return lat == null || lng == null ? null : GeoPoint(lat, lng);
  }

  bool isLive(DateTime now) {
    final start = windowStart;
    final end = windowEnd;
    if (start != null && now.isBefore(start)) return false;
    if (end != null && now.isAfter(end)) return false;
    return true;
  }

  bool hasEnded(DateTime now) {
    final end = windowEnd;
    return end != null && now.isAfter(end);
  }

  bool startsSoon(
    DateTime now, {
    Duration within = const Duration(minutes: 60),
  }) {
    final start = windowStart;
    if (start == null || !start.isAfter(now)) return false;
    return start.difference(now) <= within;
  }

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

String? _address(Object? value) {
  final text = _text(value).trim();
  return text.isEmpty ? null : text;
}

double? _number(Object? value) => value is num ? value.toDouble() : null;

DateTime? _date(Object? value) {
  return value is String ? DateTime.tryParse(value) : null;
}
