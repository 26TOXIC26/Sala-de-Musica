/// A distance in meters as the app writes it: `85 m`, `999 m`, `1.2 km`, `12 km`,
/// `343 km`. Under a kilometer it is whole meters; from 1 km it has one digit after
/// the point, until 10 km (then whole kilometers). A negative or unknown distance is
/// `0 m`.
String distanceText(double meters) {
  if (meters.isNaN || meters < 0) return '0 m';
  if (meters < 999.5) return '${meters.round()} m';
  final kilometers = meters / 1000;
  if (kilometers < 9.95) return '${kilometers.toStringAsFixed(1)} km';
  return '${kilometers.round()} km';
}
