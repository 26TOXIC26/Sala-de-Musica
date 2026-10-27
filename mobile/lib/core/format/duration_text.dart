/// A length in seconds as minutes and seconds: `6:09`, `0:30`, `75:03`. A length
/// that is not known or is negative gives `0:00`.
String durationText(int seconds) {
  final total = seconds < 0 ? 0 : seconds;
  final minutes = total ~/ 60;
  final rest = total % 60;
  return '$minutes:${rest.toString().padLeft(2, '0')}';
}

/// How much of [whole] is [part], from 0 to 1. A [whole] that is not known (zero or
/// negative) gives 0, and a [part] outside of the [whole] is cut to 0 or 1. The
/// progress line of the players uses it.
double durationShare(Duration part, Duration whole) {
  if (whole <= Duration.zero) return 0;
  return (part.inMilliseconds / whole.inMilliseconds).clamp(0.0, 1.0);
}

/// The length of a playlist in words: `1 hr 42 min`, `3 hr`, `42 min`. It is rounded to
/// the nearest minute, and a length under a minute is `1 min`. A length that is not
/// known or is negative gives `0 min`.
String longDurationText(int seconds) {
  final (hours, minutes) = _hoursAndMinutes(seconds);
  if (hours > 0 && minutes > 0) return '$hours hr $minutes min';
  if (hours > 0) return '$hours hr';
  return '$minutes min';
}

/// The same length in short: `2h 10m`, `3h`, `42m` (the cards of the grid).
String shortDurationText(int seconds) {
  final (hours, minutes) = _hoursAndMinutes(seconds);
  if (hours > 0 && minutes > 0) return '${hours}h ${minutes}m';
  if (hours > 0) return '${hours}h';
  return '${minutes}m';
}

/// The whole hours and the minutes that are left, rounded to the nearest minute (a
/// length of 1 to 29 seconds is 1 minute, not 0).
(int, int) _hoursAndMinutes(int seconds) {
  if (seconds <= 0) return (0, 0);
  var total = (seconds + 30) ~/ 60;
  if (total == 0) total = 1;
  return (total ~/ 60, total % 60);
}
