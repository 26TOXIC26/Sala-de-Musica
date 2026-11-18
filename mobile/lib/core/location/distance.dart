import 'dart:math' as math;

const double earthRadiusMeters = 6371000.0;

class GeoPoint {
  const GeoPoint(this.latitude, this.longitude);

  final double latitude;
  final double longitude;

  double distanceTo(GeoPoint other) {
    return distanceInMeters(
      latitude,
      longitude,
      other.latitude,
      other.longitude,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is GeoPoint &&
        other.latitude == latitude &&
        other.longitude == longitude;
  }

  @override
  int get hashCode => Object.hash(latitude, longitude);

  @override
  String toString() => 'GeoPoint($latitude, $longitude)';
}

double distanceInMeters(
  double latitude1,
  double longitude1,
  double latitude2,
  double longitude2,
) {
  final phi1 = _radians(latitude1);
  final phi2 = _radians(latitude2);
  final deltaPhi = _radians(latitude2 - latitude1);
  final deltaLambda = _radians(longitude2 - longitude1);

  final a =
      math.pow(math.sin(deltaPhi / 2.0), 2) +
      math.cos(phi1) *
          math.cos(phi2) *
          math.pow(math.sin(deltaLambda / 2.0), 2);
  final c = 2.0 * math.atan2(math.sqrt(a), math.sqrt(1.0 - a));
  return earthRadiusMeters * c;
}

double _radians(double degrees) => degrees * math.pi / 180.0;
