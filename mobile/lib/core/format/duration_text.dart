String durationText(int seconds) {
  final total = seconds < 0 ? 0 : seconds;
  final minutes = total ~/ 60;
  final rest = total % 60;
  return '$minutes:${rest.toString().padLeft(2, '0')}';
}

double durationShare(Duration part, Duration whole) {
  if (whole <= Duration.zero) return 0;
  return (part.inMilliseconds / whole.inMilliseconds).clamp(0.0, 1.0);
}

String longDurationText(int seconds) {
  final (hours, minutes) = _hoursAndMinutes(seconds);
  if (hours > 0 && minutes > 0) return '$hours hr $minutes min';
  if (hours > 0) return '$hours hr';
  return '$minutes min';
}

String shortDurationText(int seconds) {
  final (hours, minutes) = _hoursAndMinutes(seconds);
  if (hours > 0 && minutes > 0) return '${hours}h ${minutes}m';
  if (hours > 0) return '${hours}h';
  return '${minutes}m';
}

(int, int) _hoursAndMinutes(int seconds) {
  if (seconds <= 0) return (0, 0);
  var total = (seconds + 30) ~/ 60;
  if (total == 0) total = 1;
  return (total ~/ 60, total % 60);
}
