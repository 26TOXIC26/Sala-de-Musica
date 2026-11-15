import 'package:app/core/location/distance.dart';
import 'package:app/data/event_room.dart';
import 'package:app/data/events_controller.dart';
import 'package:app/features/events/event_filter_bar.dart';
import 'package:app/features/events/events_sections.dart';
import 'package:flutter_test/flutter_test.dart';

// The rules of the Events tab (mini phase 4.6): which events pass the search and the
// chips, and how they are sorted into the three sections.

final _now = DateTime.utc(2026, 10, 25, 20);

/// The venue of the tests.
const _venue = GeoPoint(48.8966, 2.3184);

/// 0.01 degree of latitude is about 1.1 km; 0.03 is about 3.3 km.
const _near = GeoPoint(48.9066, 2.3184);
const _far = GeoPoint(48.9266, 2.3184);

EventRoom _event({
  String id = 'e1',
  String title = 'Party',
  String description = '',
  String host = 'Alice',
  bool isPublic = true,
  bool requiresInviteLicense = false,
  GeoPoint? at = _venue,
  DateTime? start,
  DateTime? end,
  int tracks = 0,
  DateTime? createdAt,
}) {
  return EventRoom(
    id: id,
    title: title,
    description: description,
    creatorId: 'u1',
    creatorName: host,
    isPublic: isPublic,
    requiresInviteLicense: requiresInviteLicense,
    latitude: at?.latitude,
    longitude: at?.longitude,
    windowStart: start,
    windowEnd: end,
    tracksCount: tracks,
    createdAt: createdAt,
  );
}

EventsQuery _query({
  Set<EventFilter> filters = const {},
  String search = '',
  GeoPoint? position,
}) {
  return EventsQuery(
    filters: filters,
    search: search,
    now: _now,
    position: position,
  );
}

EventsData _data(
  List<EventRoom> events, {
  List<EventRoom> invitations = const [],
  Set<String> declined = const {},
}) {
  return EventsData(
    events: events,
    invitations: invitations,
    declined: declined,
  );
}

List<String> _ids(List<EventRoom> events) => [for (final e in events) e.id];

void main() {
  group('matchesSearch', () {
    final event = _event(
      title: 'Warehouse Dub',
      description: 'Deep house all night',
      host: 'Devon Vance',
    );

    test('an empty search, or only spaces, matches everything', () {
      expect(matchesSearch(event, ''), isTrue);
      expect(matchesSearch(event, '   '), isTrue);
    });

    test('finds the title, the description and the host', () {
      expect(matchesSearch(event, 'warehouse'), isTrue);
      expect(matchesSearch(event, 'deep house'), isTrue);
      expect(matchesSearch(event, 'vance'), isTrue);
    });

    test('the case and the spaces around the text do not count', () {
      expect(matchesSearch(event, '  DUB '), isTrue);
      expect(matchesSearch(event, 'dEvOn'), isTrue);
    });

    test('a text that is nowhere does not match', () {
      expect(matchesSearch(event, 'jazz'), isFalse);
      expect(matchesSearch(event, 'warehouse dub deep'), isFalse);
    });

    test('an event with no description is found by its title only', () {
      final plain = _event(title: 'Rooftop');

      expect(matchesSearch(plain, 'roof'), isTrue);
      expect(matchesSearch(plain, 'zzz'), isFalse);
    });
  });

  group('matchesFilters', () {
    test('with no chip on, every event passes', () {
      expect(matchesFilters(_event(), _query()), isTrue);
      expect(
        matchesFilters(_event(isPublic: false, at: null), _query()),
        isTrue,
      );
    });

    test('Live now: inside the window, or no window', () {
      final query = _query(filters: {EventFilter.liveNow});

      expect(matchesFilters(_event(), query), isTrue);
      expect(
        matchesFilters(
          _event(
            start: _now.subtract(const Duration(hours: 1)),
            end: _now.add(const Duration(hours: 1)),
          ),
          query,
        ),
        isTrue,
      );
      expect(
        matchesFilters(
          _event(start: _now.add(const Duration(minutes: 30))),
          query,
        ),
        isFalse,
      );
    });

    test('Starting soon: the start is in the next 60 minutes', () {
      final query = _query(filters: {EventFilter.startingSoon});

      expect(
        matchesFilters(
          _event(start: _now.add(const Duration(minutes: 30))),
          query,
        ),
        isTrue,
      );
      expect(
        matchesFilters(
          _event(start: _now.add(const Duration(minutes: 90))),
          query,
        ),
        isFalse,
      );
      // No window: it is live, it does not start.
      expect(matchesFilters(_event(), query), isFalse);
    });

    test('Live now with Starting soon is "live or about to start"', () {
      final query = _query(
        filters: {EventFilter.liveNow, EventFilter.startingSoon},
      );

      expect(matchesFilters(_event(), query), isTrue);
      expect(
        matchesFilters(
          _event(start: _now.add(const Duration(minutes: 30))),
          query,
        ),
        isTrue,
      );
      expect(
        matchesFilters(
          _event(start: _now.add(const Duration(hours: 5))),
          query,
        ),
        isFalse,
      );
    });

    test('Nearby: the venue is within 2 km of the position', () {
      expect(
        matchesFilters(
          _event(),
          _query(filters: {EventFilter.nearby}, position: _near),
        ),
        isTrue,
      );
      expect(
        matchesFilters(
          _event(),
          _query(filters: {EventFilter.nearby}, position: _far),
        ),
        isFalse,
      );
    });

    test('Nearby: no venue, or no position, matches nothing', () {
      expect(
        matchesFilters(
          _event(at: null),
          _query(filters: {EventFilter.nearby}, position: _near),
        ),
        isFalse,
      );
      expect(
        matchesFilters(_event(), _query(filters: {EventFilter.nearby})),
        isFalse,
      );
    });

    test('the distance that counts as nearby is 2000 meters', () {
      expect(nearbyMeters, 2000);
    });

    test('Public and Invite-only', () {
      final public = _event();
      final private = _event(isPublic: false);
      final licensed = _event(requiresInviteLicense: true);
      final onlyPublic = _query(filters: {EventFilter.public});
      final onlyPrivate = _query(filters: {EventFilter.inviteOnly});

      expect(matchesFilters(public, onlyPublic), isTrue);
      expect(matchesFilters(private, onlyPublic), isFalse);
      expect(matchesFilters(licensed, onlyPublic), isFalse);
      expect(matchesFilters(public, onlyPrivate), isFalse);
      expect(matchesFilters(private, onlyPrivate), isTrue);
      expect(matchesFilters(licensed, onlyPrivate), isTrue);
    });

    test('both of them on is "every event"', () {
      final both = _query(
        filters: {EventFilter.public, EventFilter.inviteOnly},
      );

      expect(matchesFilters(_event(), both), isTrue);
      expect(matchesFilters(_event(isPublic: false), both), isTrue);
    });

    test('chips of two groups narrow each other: live AND public AND near', () {
      final query = _query(
        filters: {EventFilter.liveNow, EventFilter.public, EventFilter.nearby},
        position: _near,
      );
      final upcoming = _event(start: _now.add(const Duration(hours: 3)));

      expect(matchesFilters(_event(), query), isTrue);
      expect(matchesFilters(_event(isPublic: false), query), isFalse);
      expect(matchesFilters(upcoming, query), isFalse);
      expect(
        matchesFilters(
          _event(),
          _query(
            filters: {
              EventFilter.liveNow,
              EventFilter.public,
              EventFilter.nearby,
            },
            position: _far,
          ),
        ),
        isFalse,
      );
    });
  });

  group('buildSections', () {
    test('no events: everything is empty', () {
      final sections = buildSections(_data([]), _query());

      expect(sections.isEmpty, isTrue);
      expect(sections.live, isNull);
      expect(sections.invitations, isEmpty);
      expect(sections.popular, isEmpty);
    });

    test('an event that is over is never shown', () {
      final over = _event(
        id: 'over',
        end: _now.subtract(const Duration(minutes: 1)),
      );
      final sections = buildSections(
        _data([over, _event(id: 'open')], invitations: [over]),
        _query(),
      );

      expect(_ids(sections.popular), ['open']);
      expect(sections.invitations, isEmpty);
    });

    test('without a position there is no Live Near You, and everything is '
        'popular', () {
      final sections = buildSections(_data([_event()]), _query());

      expect(sections.live, isNull);
      expect(sections.liveDistance, isNull);
      expect(_ids(sections.popular), ['e1']);
    });

    test(
      'with a position, Live Near You is the closest event that is live now',
      () {
        final sections = buildSections(
          _data([
            _event(id: 'far', at: const GeoPoint(48.9166, 2.3184)),
            _event(id: 'close', at: const GeoPoint(48.8996, 2.3184)),
            _event(id: 'middle', at: const GeoPoint(48.9066, 2.3184)),
          ]),
          _query(position: _venue),
        );

        expect(sections.live?.id, 'close');
        expect(sections.liveDistance, closeTo(333.6, 1));
        // The others are popular; the live one is not there twice.
        expect(_ids(sections.popular), unorderedEquals(['far', 'middle']));
      },
    );

    test(
      'an event that is not live yet, or has no venue, is not Live Near You',
      () {
        final sections = buildSections(
          _data([
            _event(id: 'later', start: _now.add(const Duration(hours: 2))),
            _event(id: 'nowhere', at: null),
          ]),
          _query(position: _venue),
        );

        expect(sections.live, isNull);
        expect(_ids(sections.popular), unorderedEquals(['later', 'nowhere']));
      },
    );

    test('Live Near You follows the chips and the search', () {
      final events = [
        _event(
          id: 'a',
          title: 'Jazz night',
          at: const GeoPoint(48.8976, 2.3184),
        ),
        _event(id: 'b', title: 'Techno', at: const GeoPoint(48.8966, 2.3184)),
      ];

      final sections = buildSections(
        _data(events),
        _query(position: _venue, search: 'jazz'),
      );

      expect(sections.live?.id, 'a');
      expect(sections.popular, isEmpty);
    });

    test('Popular Tonight: the longest queue first, then the newest', () {
      final sections = buildSections(
        _data([
          _event(id: 'tie none', tracks: 4),
          _event(id: 'few', tracks: 1, createdAt: DateTime.utc(2026, 10, 1)),
          _event(id: 'many', tracks: 9, createdAt: DateTime.utc(2026, 10, 2)),
          _event(
            id: 'tie old',
            tracks: 4,
            createdAt: DateTime.utc(2026, 10, 3),
          ),
          _event(
            id: 'tie new',
            tracks: 4,
            createdAt: DateTime.utc(2026, 10, 20),
          ),
        ]),
        _query(),
      );

      expect(_ids(sections.popular), [
        'many',
        'tie new',
        'tie old',
        'tie none',
        'few',
      ]);
    });

    test('events that are as good as each other stay in the order given', () {
      final sections = buildSections(
        _data([_event(id: 'x'), _event(id: 'y'), _event(id: 'z')]),
        _query(),
      );

      expect(_ids(sections.popular), ['x', 'y', 'z']);
    });

    test('the chips filter the popular events', () {
      final sections = buildSections(
        _data([_event(id: 'public'), _event(id: 'private', isPublic: false)]),
        _query(filters: {EventFilter.inviteOnly}),
      );

      expect(_ids(sections.popular), ['private']);
    });

    test('the search filters the popular events', () {
      final sections = buildSections(
        _data([
          _event(id: 'a', title: 'Jazz'),
          _event(id: 'b', title: 'Techno'),
        ]),
        _query(search: 'tech'),
      );

      expect(_ids(sections.popular), ['b']);
    });
  });

  group('invitations', () {
    test('an invitation is shown once: in Your Invitations, not in Popular '
        'Tonight', () {
      final invited = _event(id: 'inv', isPublic: false);
      final sections = buildSections(
        _data([invited, _event(id: 'other')], invitations: [invited]),
        _query(),
      );

      expect(_ids(sections.invitations), ['inv']);
      expect(_ids(sections.popular), ['other']);
    });

    test('a declined invitation is gone from every section', () {
      final invited = _event(id: 'inv');
      final sections = buildSections(
        _data([invited], invitations: [invited], declined: {'inv'}),
        _query(),
      );

      expect(sections.invitations, isEmpty);
      expect(sections.popular, isEmpty);
      expect(sections.live, isNull);
      expect(sections.isEmpty, isTrue);
    });

    test(
      'an invited event is not Live Near You (it is in the invitations)',
      () {
        final invited = _event(id: 'inv');
        final sections = buildSections(
          _data([invited], invitations: [invited]),
          _query(position: _venue),
        );

        expect(sections.live, isNull);
        expect(_ids(sections.invitations), ['inv']);
      },
    );

    test('the chips do not hide an invitation', () {
      final upcoming = _event(
        id: 'inv',
        isPublic: false,
        start: _now.add(const Duration(days: 2)),
      );
      final sections = buildSections(
        _data([upcoming], invitations: [upcoming]),
        _query(filters: {EventFilter.liveNow, EventFilter.public}),
      );

      expect(_ids(sections.invitations), ['inv']);
    });

    test('the search does filter the invitations', () {
      final a = _event(id: 'a', title: 'Midnight Grooves');
      final b = _event(id: 'b', title: 'Brunch');
      final sections = buildSections(
        _data([a, b], invitations: [a, b]),
        _query(search: 'midnight'),
      );

      expect(_ids(sections.invitations), ['a']);
    });

    test('an invitation keeps the order of the backend', () {
      final list = [_event(id: 'one'), _event(id: 'two'), _event(id: 'three')];
      final sections = buildSections(_data(list, invitations: list), _query());

      expect(_ids(sections.invitations), ['one', 'two', 'three']);
    });
  });

  group('EventsSections', () {
    test('is empty only when the three parts are empty', () {
      expect(const EventsSections().isEmpty, isTrue);
      expect(EventsSections(live: _event()).isEmpty, isFalse);
      expect(EventsSections(invitations: [_event()]).isEmpty, isFalse);
      expect(EventsSections(popular: [_event()]).isEmpty, isFalse);
    });
  });

  group('Live Near You with two events at the same distance', () {
    test('the first one of the list stays', () {
      final sections = buildSections(
        _data([_event(id: 'first'), _event(id: 'second')]),
        _query(position: _near),
      );

      expect(sections.live?.id, 'first');
      expect(_ids(sections.popular), ['second']);
    });
  });
}
