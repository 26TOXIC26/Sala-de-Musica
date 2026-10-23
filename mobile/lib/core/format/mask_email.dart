/// The email as the Profile page shows it: the first letter, three stars, and the
/// end of the address (from the `@`). `alice@42.fr` becomes `a***@42.fr`.
///
/// The page is read over a shoulder, and the full address is in Settings and in
/// the Edit page. A text that has no name before an `@` (or no `@`) is not an
/// email: only its first letter is kept.
String maskEmail(String email) {
  final text = email.trim();
  if (text.isEmpty) return '';
  // `runes`, so an emoji or a letter with its mark counts as one character.
  final first = String.fromCharCode(text.runes.first);
  final at = text.lastIndexOf('@');
  if (at <= 0) return '$first***';
  return '$first***${text.substring(at)}';
}
