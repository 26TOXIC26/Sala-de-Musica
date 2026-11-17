import 'package:app/core/location/distance.dart';
import 'package:app/features/events/create_room_draft.dart';
import 'package:app/features/events/voting_rule.dart';
import 'package:flutter_test/flutter_test.dart';

// The values of the Create Room form and the rules about them (mini phase 4.10, plan
// 5.4): a title is needed, the event closes after it starts, and the rule *Location +
// Time Restricted* needs a place.

final _start = DateTime(2026, 10, 25, 21);
final _end = DateTime(2026, 10, 26, 2);
const _place = GeoPoint(48.8966, 2.3184);

CreateRoomDraft _draft({
  String title = 'Midnight Grooves',
  DateTime? start,
  DateTime? end,
  VotingRule rule = VotingRule.everyone,
  GeoPoint? position,
  bool isPublic = true,
  double radius = 50,
}) {
  return CreateRoomDraft(
    title: title,
    start: start ?? _start,
    end: end ?? _end,
    rule: rule,
    position: position,
    isPublic: isPublic,
    radiusMeters: radius,
  );
}

void main() {
  group('the defaults', () {
    test('an empty title and description, public, for everyone, 50 meters, no '
        'place', () {
      final draft = CreateRoomDraft(start: _start, end: _end);

      expect(draft.title, '');
      expect(draft.description, '');
      expect(draft.start, _start);
      expect(draft.end, _end);
      expect(draft.isPublic, isTrue);
      expect(draft.rule, VotingRule.everyone);
      expect(draft.radiusMeters, 50);
      expect(draft.position, isNull);
    });

    test('the longest title is 200 letters, like the backend', () {
      expect(maxRoomTitleLength, 200);
    });
  });

  group('copyWith', () {
    test('changes only what is given', () {
      final draft = _draft(position: _place, rule: VotingRule.locationAndTime);

      final changed = draft.copyWith(title: 'Other', radiusMeters: 80);

      expect(changed.title, 'Other');
      expect(changed.radiusMeters, 80);
      expect(changed.start, _start);
      expect(changed.end, _end);
      expect(changed.rule, VotingRule.locationAndTime);
      expect(changed.position, _place);
      expect(changed.isPublic, isTrue);
      expect(changed.description, '');
    });

    test('changes each value', () {
      final other = DateTime(2030);
      final draft = _draft();

      expect(draft.copyWith(description: 'x').description, 'x');
      expect(draft.copyWith(start: other).start, other);
      expect(draft.copyWith(end: other).end, other);
      expect(draft.copyWith(isPublic: false).isPublic, isFalse);
      expect(
        draft.copyWith(rule: VotingRule.invitedOnly).rule,
        VotingRule.invitedOnly,
      );
      expect(draft.copyWith(position: _place).position, _place);
    });

    test('withoutPosition takes the place away and keeps the rest', () {
      final draft = _draft(
        position: _place,
        isPublic: false,
        rule: VotingRule.locationAndTime,
        radius: 70,
      ).copyWith(description: 'Soul');

      final cleared = draft.withoutPosition();

      expect(cleared.position, isNull);
      expect(cleared.title, 'Midnight Grooves');
      expect(cleared.description, 'Soul');
      expect(cleared.start, _start);
      expect(cleared.end, _end);
      expect(cleared.isPublic, isFalse);
      expect(cleared.rule, VotingRule.locationAndTime);
      expect(cleared.radiusMeters, 70);
    });
  });

  group('the problems', () {
    test('a good draft has none', () {
      expect(_draft().problems.isEmpty, isTrue);
      expect(_draft().problems.title, isNull);
      expect(_draft().problems.time, isNull);
      expect(_draft().problems.place, isNull);
    });

    test('a title is needed: empty, or only spaces', () {
      expect(_draft(title: '').problems.title, 'Give your room a name.');
      expect(_draft(title: '   ').problems.title, 'Give your room a name.');
      expect(_draft(title: ' \n ').problems.title, 'Give your room a name.');
      expect(_draft(title: ' a ').problems.title, isNull);
      expect(_draft(title: '').problems.isEmpty, isFalse);
    });

    test('the event closes after it starts: the same moment is too early', () {
      expect(
        _draft(end: _start.subtract(const Duration(minutes: 1))).problems.time,
        'It must close after it starts.',
      );
      expect(
        _draft(end: _start).problems.time,
        'It must close after it starts.',
      );
      expect(
        _draft(end: _start.add(const Duration(minutes: 1))).problems.time,
        isNull,
      );
    });

    test('Location + Time Restricted needs a place', () {
      expect(
        _draft(rule: VotingRule.locationAndTime).problems.place,
        'Add your position to use this rule.',
      );
      expect(
        _draft(
          rule: VotingRule.locationAndTime,
          position: _place,
        ).problems.place,
        isNull,
      );
    });

    test('the other rules do not need a place', () {
      expect(_draft(rule: VotingRule.everyone).problems.place, isNull);
      expect(_draft(rule: VotingRule.invitedOnly).problems.place, isNull);
    });

    test('several problems come together', () {
      final problems = _draft(
        title: '',
        end: _start,
        rule: VotingRule.locationAndTime,
      ).problems;

      expect(problems.title, CreateRoomProblems.titleMissing);
      expect(problems.time, CreateRoomProblems.closesTooEarly);
      expect(problems.place, CreateRoomProblems.placeMissing);
      expect(problems.isEmpty, isFalse);
    });

    test('the sentences', () {
      expect(CreateRoomProblems.titleMissing, 'Give your room a name.');
      expect(
        CreateRoomProblems.closesTooEarly,
        'It must close after it starts.',
      );
      expect(
        CreateRoomProblems.placeMissing,
        'Add your position to use this rule.',
      );
    });

    test('no problem at all is empty; one problem alone is not', () {
      expect(const CreateRoomProblems().isEmpty, isTrue);
      expect(const CreateRoomProblems(title: 'a').isEmpty, isFalse);
      expect(const CreateRoomProblems(time: 'a').isEmpty, isFalse);
      expect(const CreateRoomProblems(place: 'a').isEmpty, isFalse);
    });
  });

  group('the summary line', () {
    test('Public Room and Private Room', () {
      expect(_draft().summary, startsWith('Public Room · '));
      expect(_draft(isPublic: false).summary, startsWith('Private Room · '));
    });

    test('what the rule says', () {
      expect(_draft().summary, 'Public Room · Everyone votes');
      expect(
        _draft(rule: VotingRule.invitedOnly).summary,
        'Public Room · Invited only',
      );
      expect(
        _draft(rule: VotingRule.locationAndTime, radius: 70).summary,
        'Public Room · 70 m geofence',
      );
    });

    test('the radius is rounded to whole meters', () {
      expect(
        _draft(rule: VotingRule.locationAndTime, radius: 49.6).summary,
        'Public Room · 50 m geofence',
      );
    });
  });

  group('a private room has no rule to choose', () {
    test('whatever rule was chosen, everyone in the room votes', () {
      for (final rule in VotingRule.values) {
        expect(
          _draft(isPublic: false, rule: rule).effectiveRule,
          VotingRule.everyone,
          reason: '$rule',
        );
      }
    });

    test('a public room keeps the rule that was chosen', () {
      for (final rule in VotingRule.values) {
        expect(_draft(rule: rule).effectiveRule, rule, reason: '$rule');
      }
    });

    test(
      'the chosen rule is kept: it is back when the room is public again',
      () {
        final draft = _draft(rule: VotingRule.invitedOnly);

        final private = draft.copyWith(isPublic: false);
        expect(private.rule, VotingRule.invitedOnly);
        expect(
          private.copyWith(isPublic: true).effectiveRule,
          VotingRule.invitedOnly,
        );
      },
    );

    test('the summary says that everyone invited votes', () {
      for (final rule in VotingRule.values) {
        expect(
          _draft(isPublic: false, rule: rule, radius: 70).summary,
          'Private Room · Everyone invited votes',
          reason: '$rule',
        );
      }
    });

    test('Location + Time does not ask for a place (the rule is not used)', () {
      final draft = _draft(isPublic: false, rule: VotingRule.locationAndTime);

      expect(draft.problems.place, isNull);
      expect(draft.problems.isEmpty, isTrue);
    });

    test('the room goes with no license and no radius', () {
      for (final rule in VotingRule.values) {
        final event = _draft(
          isPublic: false,
          rule: rule,
          position: _place,
          radius: 80,
        ).toNewEvent();

        expect(event.isPublic, isFalse, reason: '$rule');
        expect(event.requiresInviteLicense, isFalse, reason: '$rule');
        expect(event.requiresGeoTimeLicense, isFalse, reason: '$rule');
        expect(event.radiusMeters, isNull, reason: '$rule');
      }
    });
  });

  group('toNewEvent (4.12)', () {
    test('the texts are trimmed', () {
      final event = CreateRoomDraft(
        title: '  Midnight Grooves  ',
        description: '\n Soul all night \n',
        start: _start,
        end: _end,
      ).toNewEvent();

      expect(event.title, 'Midnight Grooves');
      expect(event.description, 'Soul all night');
    });

    test('the times, and public or private, go as they are', () {
      final event = _draft(isPublic: false).toNewEvent();

      expect(event.isPublic, isFalse);
      expect(event.start, _start);
      expect(event.end, _end);
    });

    test('the rule Everyone has no license', () {
      final event = _draft().toNewEvent();

      expect(event.requiresInviteLicense, isFalse);
      expect(event.requiresGeoTimeLicense, isFalse);
    });

    test('the rule Invited only has the invite license only', () {
      final event = _draft(rule: VotingRule.invitedOnly).toNewEvent();

      expect(event.requiresInviteLicense, isTrue);
      expect(event.requiresGeoTimeLicense, isFalse);
    });

    test(
      'the rule Location + Time has the geo license, the place and the radius',
      () {
        final event = _draft(
          rule: VotingRule.locationAndTime,
          position: _place,
          radius: 80,
        ).toNewEvent();

        expect(event.requiresInviteLicense, isFalse);
        expect(event.requiresGeoTimeLicense, isTrue);
        expect(event.latitude, 48.8966);
        expect(event.longitude, 2.3184);
        expect(event.radiusMeters, 80);
      },
    );

    test(
      'a place is sent for any rule, the radius only for Location + Time',
      () {
        final event = _draft(position: _place, radius: 80).toNewEvent();

        expect(event.latitude, 48.8966);
        expect(event.longitude, 2.3184);
        expect(event.radiusMeters, isNull);
      },
    );

    test('no place: no latitude and no longitude', () {
      final event = _draft().toNewEvent();

      expect(event.latitude, isNull);
      expect(event.longitude, isNull);
    });

    test('the body that goes to the backend has the names of the backend', () {
      final body = _draft(
        rule: VotingRule.locationAndTime,
        position: _place,
        radius: 120,
      ).toNewEvent().toJson();

      expect(body['title'], 'Midnight Grooves');
      expect(body['requires_geo_time_license'], isTrue);
      expect(body['geo_radius_meters'], 120.0);
      expect(body['time_window_start'], _start.toUtc().toIso8601String());
    });
  });
}
