String maskEmail(String email) {
  final text = email.trim();
  if (text.isEmpty) return '';
  final first = String.fromCharCode(text.runes.first);
  final at = text.lastIndexOf('@');
  if (at <= 0) return '$first***';
  return '$first***${text.substring(at)}';
}
