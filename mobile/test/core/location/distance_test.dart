import 'package:app/core/location/distance.dart';
import 'package:flutter_test/flutter_test.dart';

// The numbers on the right were given by the BACKEND (`calculate_haversine_distance` in
// `backend/apps/events/services.py`, run in the container on 2026-10-24), so the phone
// and the server agree on how far somebody is from a venue.
const _backend = <String, (double, double, double, double, double)>{
  'Paris to London': (48.8566, 2.3522, 51.5074, -0.1278, 343556.06034104165),
  'Eiffel Tower to Louvre': (
    48.8584,
    2.2945,
    48.8606,
    2.3376,
    3162.49928500955,
  ),
  'the same place': (48.8566, 2.3522, 48.8566, 2.3522, 0.0),
  'one degree on the equator': (0.0, 0.0, 0.0, 1.0, 111194.92664455874),
  'pole to pole': (90.0, 0.0, -90.0, 0.0, 20015086.79602057),
  'across the antimeridian': (0.0, 179.5, 0.0, -179.5, 111194.92664455905),
  '100 meters north': (48.8566, 2.3522, 48.8575, 2.3522, 100.07543398026468),
  'New York to Tokyo': (
    40.7128,
    -74.0060,
    35.6762,
    139.6503,
    10851732.848762305,
  ),
};

void main() {
  group('distanceInMeters gives the same numbers as the backend', () {
    for (final entry in _backend.entries) {
      test(entry.key, () {
        final (lat1, lon1, lat2, lon2, expected) = entry.value;

        // The same formula in Dart and in Python: the same number, to a millionth of
        // a meter (the two languages round a little differently).
        expect(
          distanceInMeters(lat1, lon1, lat2, lon2),
          closeTo(expected, 0.000001),
        );
      });
    }
  });

  group('the shape of a distance', () {
    test('it is the same in both directions', () {
      expect(
        distanceInMeters(48.8566, 2.3522, 51.5074, -0.1278),
        closeTo(distanceInMeters(51.5074, -0.1278, 48.8566, 2.3522), 0.001),
      );
    });

    test('it is never negative, and 0 for the same place', () {
      expect(distanceInMeters(10, 20, 10, 20), 0);
      expect(
        distanceInMeters(-33.8688, 151.2093, 37.7749, -122.4194),
        greaterThan(0),
      );
    });

    test('half of the Earth is half of the circumference', () {
      expect(
        distanceInMeters(0, 0, 0, 180),
        closeTo(3.141592653589793 * earthRadiusMeters, 0.001),
      );
    });

    test('the radius is the one of the backend', () {
      expect(earthRadiusMeters, 6371000.0);
    });

    test('an event with a radius of 100 meters: 99 inside, 101 outside', () {
      // 0.0009 degrees of latitude is about 100.08 meters.
      const venue = GeoPoint(48.8566, 2.3522);
      expect(
        venue.distanceTo(const GeoPoint(48.8566 + 0.00089, 2.3522)),
        lessThan(100),
      );
      expect(
        venue.distanceTo(const GeoPoint(48.8566 + 0.00091, 2.3522)),
        greaterThan(100),
      );
    });
  });

  group('GeoPoint', () {
    test('distanceTo is distanceInMeters between the two points', () {
      const paris = GeoPoint(48.8566, 2.3522);
      const london = GeoPoint(51.5074, -0.1278);
      expect(paris.distanceTo(london), closeTo(343556.06034104165, 0.000001));
    });

    test('two points with the same numbers are equal', () {
      expect(const GeoPoint(1, 2), const GeoPoint(1, 2));
      expect(const GeoPoint(1, 2).hashCode, const GeoPoint(1, 2).hashCode);
      expect(const GeoPoint(1, 2), isNot(const GeoPoint(1, 3)));
      expect(const GeoPoint(1, 2), isNot(const GeoPoint(2, 2)));
    });

    test('toString shows the numbers', () {
      expect(const GeoPoint(1.5, 2.5).toString(), 'GeoPoint(1.5, 2.5)');
    });
  });
}
