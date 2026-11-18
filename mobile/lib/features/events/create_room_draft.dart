import '../../core/location/distance.dart';
import '../../data/new_event.dart';
import 'voting_rule.dart';

const int maxRoomTitleLength = 200;

class CreateRoomDraft {
  const CreateRoomDraft({
    this.title = '',
    this.description = '',
    required this.start,
    required this.end,
    this.isPublic = true,
    this.rule = VotingRule.everyone,
    this.radiusMeters = 50,
    this.position,
  });

  final String title;
  final String description;

  final DateTime start;
  final DateTime end;

  final bool isPublic;

  final VotingRule rule;

  final double radiusMeters;

  final GeoPoint? position;

  CreateRoomDraft copyWith({
    String? title,
    String? description,
    DateTime? start,
    DateTime? end,
    bool? isPublic,
    VotingRule? rule,
    double? radiusMeters,
    GeoPoint? position,
  }) {
    return CreateRoomDraft(
      title: title ?? this.title,
      description: description ?? this.description,
      start: start ?? this.start,
      end: end ?? this.end,
      isPublic: isPublic ?? this.isPublic,
      rule: rule ?? this.rule,
      radiusMeters: radiusMeters ?? this.radiusMeters,
      position: position ?? this.position,
    );
  }

  CreateRoomDraft withoutPosition() {
    return CreateRoomDraft(
      title: title,
      description: description,
      start: start,
      end: end,
      isPublic: isPublic,
      rule: rule,
      radiusMeters: radiusMeters,
    );
  }

  VotingRule get effectiveRule => isPublic ? rule : VotingRule.everyone;

  String get summary {
    final room = isPublic ? 'Public Room' : 'Private Room';
    final votes = switch (effectiveRule) {
      VotingRule.everyone =>
        isPublic ? 'Everyone votes' : 'Everyone invited votes',
      VotingRule.invitedOnly => 'Invited only',
      VotingRule.locationAndTime => '${radiusMeters.round()} m geofence',
    };
    return '$room · $votes';
  }

  NewEvent toNewEvent() {
    final place = position;
    final rule = effectiveRule;
    return NewEvent(
      title: title.trim(),
      description: description.trim(),
      isPublic: isPublic,
      requiresInviteLicense: rule.requiresInviteLicense,
      requiresGeoTimeLicense: rule.requiresGeoTimeLicense,
      latitude: place?.latitude,
      longitude: place?.longitude,
      radiusMeters: rule.requiresGeoTimeLicense ? radiusMeters : null,
      start: start,
      end: end,
    );
  }

  CreateRoomProblems get problems {
    return CreateRoomProblems(
      title: title.trim().isEmpty ? CreateRoomProblems.titleMissing : null,
      time: end.isAfter(start) ? null : CreateRoomProblems.closesTooEarly,
      place: effectiveRule.requiresGeoTimeLicense && position == null
          ? CreateRoomProblems.placeMissing
          : null,
    );
  }
}

class CreateRoomProblems {
  const CreateRoomProblems({this.title, this.time, this.place});

  static const String titleMissing = 'Give your room a name.';
  static const String closesTooEarly = 'It must close after it starts.';
  static const String placeMissing = 'Add your position to use this rule.';

  final String? title;

  final String? time;

  final String? place;

  bool get isEmpty => title == null && time == null && place == null;
}
