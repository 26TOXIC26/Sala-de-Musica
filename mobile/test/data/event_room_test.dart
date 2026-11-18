import 'package:app/data/event_room.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_backend.dart';

// One event room as the backend writes it (mini phase 4.6). The row of the tests is
// the seed event, as `GET events/` of the real backend gave it on 2026-10-25.

EventRoom _event({DateTime? start, DateTime? end}) {
  return EventRoom(
    id: 'e1',
    title: 'Party',
    creatorId: 'u1',
    creatorName: 'Alice',
    isPublic: true,
    windowStart: start,
    windowEnd: end,
  );
}

void main() {
  group('fromAnswer', () {
    test('reads the seed event of the real backend', () {
      final event = EventRoom.fromAnswer(sampleEvent())!;

      expect(event.id, '1e684429-2d40-4da5-8f23-37ad4b691cf7');
      expect(event.title, '42 School Rooftop Party');
      expect(
        event.description,
        'Live collaborative queue for the weekend party at 42!',
      );
      expect(event.creatorId, '68b53d36-6477-48ac-b1c1-5bd535e9d10d');
      expect(event.creatorName, 'Alice Wonder');
      expect(event.isPublic, isTrue);
      expect(event.requiresInviteLicense, isFalse);
      expect(event.requiresGeoTimeLicense, isFalse);
      expect(event.latitude, 48.8966);
      expect(event.longitude, 2.3184);
      expect(event.radiusMeters, 300);
      expect(event.windowStart, isNull);
      expect(event.windowEnd, isNull);
      expect(event.tracksCount, 3);
      expect(event.createdAt, DateTime.utc(2026, 10, 18, 17, 33, 58, 525, 824));
    });

    test('reads the licenses, the window and a private event', () {
      final event = EventRoom.fromAnswer(
        sampleEvent(
          isPublic: false,
          requiresInviteLicense: true,
          requiresGeoTimeLicense: true,
          windowStart: '2026-10-25T20:00:00Z',
          windowEnd: '2026-10-26T02:00:00Z',
        ),
      )!;

      expect(event.isPublic, isFalse);
      expect(event.requiresInviteLicense, isTrue);
      expect(event.requiresGeoTimeLicense, isTrue);
      expect(event.windowStart, DateTime.utc(2026, 10, 25, 20));
      expect(event.windowEnd, DateTime.utc(2026, 10, 26, 2));
    });

    test('a row that is not a map, or has no id, is left out', () {
      expect(EventRoom.fromAnswer(null), isNull);
      expect(EventRoom.fromAnswer('hello'), isNull);
      expect(EventRoom.fromAnswer([1, 2]), isNull);
      expect(EventRoom.fromAnswer({'title': 'No id'}), isNull);
      expect(EventRoom.fromAnswer({'id': '  ', 'title': 'Blank id'}), isNull);
      expect(EventRoom.fromAnswer({'id': 5, 'title': 'Number id'}), isNull);
    });

    test(
      'a missing name is Untitled event or Someone, a missing description is '
      'empty',
      () {
        final event = EventRoom.fromAnswer({'id': 'e1'})!;

        expect(event.title, 'Untitled event');
        expect(event.creatorName, 'Someone');
        expect(event.description, '');
        expect(event.creatorId, '');
      },
    );

    test('the texts are trimmed', () {
      final event = EventRoom.fromAnswer(
        sampleEvent(
          title: '  Party  ',
          creatorName: ' Bob ',
          description: ' x ',
        ),
      )!;

      expect(event.title, 'Party');
      expect(event.creatorName, 'Bob');
      expect(event.description, 'x');
    });

    test('a missing is_public means public (the default of the backend); only '
        'false is private', () {
      expect(EventRoom.fromAnswer({'id': 'e1'})!.isPublic, isTrue);
      expect(
        EventRoom.fromAnswer({'id': 'e1', 'is_public': 'no'})!.isPublic,
        isTrue,
      );
      expect(
        EventRoom.fromAnswer({'id': 'e1', 'is_public': false})!.isPublic,
        isFalse,
      );
    });

    test('the licenses are off unless they are exactly true', () {
      final event = EventRoom.fromAnswer({
        'id': 'e1',
        'requires_invite_license': 'yes',
        'requires_geo_time_license': 1,
      })!;

      expect(event.requiresInviteLicense, isFalse);
      expect(event.requiresGeoTimeLicense, isFalse);
    });

    test('numbers and dates of the wrong type are ignored; an integer is a '
        'number too', () {
      final event = EventRoom.fromAnswer({
        'id': 'e1',
        'geo_latitude': 'north',
        'geo_longitude': 2,
        'geo_radius_meters': null,
        'time_window_start': 12,
        'time_window_end': 'not a date',
        'tracks_count': '5',
        'created_at': false,
      })!;

      expect(event.latitude, isNull);
      expect(event.longitude, 2.0);
      expect(event.radiusMeters, isNull);
      expect(event.windowStart, isNull);
      expect(event.windowEnd, isNull);
      expect(event.tracksCount, 0);
      expect(event.createdAt, isNull);
    });

    test('tracks_count may be a decimal number: it is cut', () {
      expect(
        EventRoom.fromAnswer({'id': 'e1', 'tracks_count': 4.0})!.tracksCount,
        4,
      );
    });
  });

  group('the photo of the host (mini phase 8.5)', () {
    test('is the address of creator_avatar', () {
      final event = EventRoom.fromAnswer(
        sampleEvent(creatorAvatar: 'https://example.com/hanna.png'),
      )!;

      expect(event.creatorAvatarUrl, 'https://example.com/hanna.png');
    });

    test('is null for none, an empty text or a value of the wrong type', () {
      for (final value in [null, '', '   ', 7, true, <String>[]]) {
        final row = {...sampleEvent(), 'creator_avatar': value};
        expect(
          EventRoom.fromAnswer(row)!.creatorAvatarUrl,
          isNull,
          reason: '$value',
        );
      }
      final without = sampleEvent()..remove('creator_avatar');
      expect(EventRoom.fromAnswer(without)!.creatorAvatarUrl, isNull);
    });

    test('has no spaces around it', () {
      final row = {
        ...sampleEvent(),
        'creator_avatar': '  https://x.test/a.png ',
      };

      expect(
        EventRoom.fromAnswer(row)!.creatorAvatarUrl,
        'https://x.test/a.png',
      );
    });
  });

  group('location', () {
    test('is the venue when both numbers are there', () {
      final point = EventRoom.fromAnswer(sampleEvent())!.location!;

      expect(point.latitude, 48.8966);
      expect(point.longitude, 2.3184);
    });

    test('is null when one of the numbers is missing', () {
      expect(
        EventRoom.fromAnswer(sampleEvent(latitude: null))!.location,
        isNull,
      );
      expect(
        EventRoom.fromAnswer(sampleEvent(longitude: null))!.location,
        isNull,
      );
    });
  });

  group('isLive', () {
    final now = DateTime.utc(2026, 10, 25, 20);

    test('an event with no window is always open', () {
      expect(_event().isLive(now), isTrue);
    });

    test('inside the window is live, also on the two edges', () {
      final event = _event(
        start: now.subtract(const Duration(hours: 1)),
        end: now.add(const Duration(hours: 1)),
      );

      expect(event.isLive(now), isTrue);
      expect(_event(start: now, end: now).isLive(now), isTrue);
    });

    test('before the start and after the end is not live', () {
      expect(
        _event(start: now.add(const Duration(minutes: 1))).isLive(now),
        isFalse,
      );
      expect(
        _event(end: now.subtract(const Duration(minutes: 1))).isLive(now),
        isFalse,
      );
    });

    test(
      'a window with only a start, or only an end, is open on the other side',
      () {
        expect(
          _event(start: now.subtract(const Duration(days: 9))).isLive(now),
          isTrue,
        );
        expect(
          _event(end: now.add(const Duration(days: 9))).isLive(now),
          isTrue,
        );
      },
    );
  });

  group('hasEnded', () {
    final now = DateTime.utc(2026, 10, 25, 20);

    test('is true only after the end', () {
      expect(_event().hasEnded(now), isFalse);
      expect(_event(end: now).hasEnded(now), isFalse);
      expect(
        _event(end: now.subtract(const Duration(seconds: 1))).hasEnded(now),
        isTrue,
      );
      expect(
        _event(end: now.add(const Duration(seconds: 1))).hasEnded(now),
        isFalse,
      );
    });
  });

  group('startsSoon', () {
    final now = DateTime.utc(2026, 10, 25, 20);

    test('is true when the start is in the next 60 minutes', () {
      expect(
        _event(start: now.add(const Duration(minutes: 40))).startsSoon(now),
        isTrue,
      );
      expect(
        _event(start: now.add(const Duration(minutes: 60))).startsSoon(now),
        isTrue,
      );
    });

    test('is false when it is later, already started, or has no start', () {
      expect(
        _event(start: now.add(const Duration(minutes: 61))).startsSoon(now),
        isFalse,
      );
      expect(_event(start: now).startsSoon(now), isFalse);
      expect(
        _event(start: now.subtract(const Duration(minutes: 5))).startsSoon(now),
        isFalse,
      );
      expect(_event().startsSoon(now), isFalse);
    });

    test('the time that counts as soon can be changed', () {
      final event = _event(start: now.add(const Duration(minutes: 90)));

      expect(event.startsSoon(now), isFalse);
      expect(event.startsSoon(now, within: const Duration(hours: 2)), isTrue);
    });
  });

  group('the defaults of the constructor', () {
    test('an event that is made with only its names has no license, no queue '
        'and no venue', () {
      const event = EventRoom(
        id: 'e1',
        title: 'Party',
        creatorId: 'u1',
        creatorName: 'Alice',
        isPublic: true,
      );

      expect(event.description, '');
      expect(event.requiresInviteLicense, isFalse);
      expect(event.requiresGeoTimeLicense, isFalse);
      expect(event.tracksCount, 0);
      expect(event.location, isNull);
      expect(event.windowStart, isNull);
      expect(event.windowEnd, isNull);
      expect(event.createdAt, isNull);
    });
  });

  group('the Premium mark of the host (bonus VI.3)', () {
    test('creator_is_premium is read, and the default is Free', () {
      expect(
        EventRoom.fromAnswer(sampleEvent(creatorPremium: true))!.creatorPremium,
        isTrue,
      );
      expect(EventRoom.fromAnswer(sampleEvent())!.creatorPremium, isFalse);
    });
  });
}
