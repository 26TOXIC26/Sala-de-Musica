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
