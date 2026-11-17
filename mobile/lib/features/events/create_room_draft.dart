import '../../core/location/distance.dart';
import '../../data/new_event.dart';
import 'voting_rule.dart';

/// The longest title that the backend accepts (`title` of `POST events/`).
const int maxRoomTitleLength = 200;

/// What the user has filled in on the Create Room page: the values of the form, kept
/// outside of the page (see `createRoomDraftProvider`) so that the review page and the
/// button *Edit* find them again.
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

  /// When the event starts and when it closes.
  final DateTime start;
  final DateTime end;

  /// Public (anybody can find it) or private (only the invited).
  final bool isPublic;

  /// The rule that the user chose for a public room. A private room has no choice: see
  /// [effectiveRule].
  final VotingRule rule;

  /// The radius of the rule *Location + Time Restricted*, in meters.
  final double radiusMeters;

  /// The place of the event (the position of the user when they asked for it), or
  /// `null` when there is none yet.
  final GeoPoint? position;

  /// The same draft with other values. A value that is not given stays. [position] has
  /// no way to say "none": use [withoutPosition].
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

  /// The same draft with no place.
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

  /// Who can vote, for real. In a public room it is the [rule] that the user chose. In a
  /// private room it is always *Everyone in Room*: only the invited people can find the
  /// room, and every one of them votes, with no exception. (The chosen [rule] is kept, so
  /// the user finds it again when the room goes back to public.)
  VotingRule get effectiveRule => isPublic ? rule : VotingRule.everyone;

  /// One short line that sums the room up, for the bottom of the page: `Public Room ·
  /// Everyone votes`, `Private Room · Everyone invited votes`, `Public Room · 50 m
  /// geofence`.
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

  /// The event that this draft becomes when the user launches the room.
  ///
  /// The texts are trimmed. The place is sent whenever there is one (even for a rule
  /// that does not need it: *Live Near You* uses it to say how far the event is). The
  /// radius is sent only with the rule *Location + Time Restricted*; for the other
  /// rules the bar of the radius is not on the screen, so the backend keeps its own
  /// default. A private room sends no license at all (see [effectiveRule]).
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

  /// What is wrong with the draft (nothing, when it can go to the review page).
  ///
  /// The rules (plan 5.4): a title is needed, the event closes after it starts, and the
  /// rule *Location + Time Restricted* (a public room only) needs a place.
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

/// The problems of a [CreateRoomDraft]: the sentence for each field that is wrong, and
/// `null` for a field that is fine.
class CreateRoomProblems {
  const CreateRoomProblems({this.title, this.time, this.place});

  static const String titleMissing = 'Give your room a name.';
  static const String closesTooEarly = 'It must close after it starts.';
  static const String placeMissing = 'Add your position to use this rule.';

  /// The problem with the title.
  final String? title;

  /// The problem with the two times.
  final String? time;

  /// The problem with the place.
  final String? place;

  /// Is everything fine?
  bool get isEmpty => title == null && time == null && place == null;
}
