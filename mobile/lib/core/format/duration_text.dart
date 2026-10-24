/// A length in seconds as minutes and seconds: `6:09`, `0:30`, `75:03`. A length
/// that is not known or is negative gives `0:00`.
String durationText(int seconds) {
  final total = seconds < 0 ? 0 : seconds;
  final minutes = total ~/ 60;
  final rest = total % 60;
  return '$minutes:${rest.toString().padLeft(2, '0')}';
}
