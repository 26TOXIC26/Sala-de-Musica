String distanceText(double meters) {
  if (meters.isNaN || meters < 0) return '0 m';
  if (meters < 999.5) return '${meters.round()} m';
  final kilometers = meters / 1000;
  if (kilometers < 9.95) return '${kilometers.toStringAsFixed(1)} km';
  return '${kilometers.round()} km';
}
