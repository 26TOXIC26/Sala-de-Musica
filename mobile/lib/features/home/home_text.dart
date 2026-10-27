// The words of the top of the Home page that come from the time and the name.

const _days = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// The greeting for the hour of the phone: *Good morning* from 5 to 11, *Good afternoon*
/// from 12 to 17, *Good evening* from 18 to 4.
String greetingFor(DateTime now) {
  final hour = now.toLocal().hour;
  if (hour >= 5 && hour < 12) return 'Good morning';
  if (hour >= 12 && hour < 18) return 'Good afternoon';
  return 'Good evening';
}

/// The first word of a name (*Maya* for *Maya Lin*), or `null` when there is no name.
String? firstName(String? name) {
  final words = (name ?? '').trim().split(RegExp(r'\s+'));
  return words.first.isEmpty ? null : words.first;
}

/// The whole greeting: *Good evening, Maya*, or *Good evening* without a name.
String greetingLine(DateTime now, String? name) {
  final first = firstName(name);
  return first == null ? greetingFor(now) : '${greetingFor(now)}, $first';
}

/// The small line above the greeting: the day of the phone, in capital letters, like
/// *TUESDAY · 27 OCTOBER*. (Figma writes a place there, *STUDIO SESSION · BROOKLYN, NY*;
/// the backend has no place for a user, so the app writes the day.)
String dayLine(DateTime now) {
  final local = now.toLocal();
  final day = _days[local.weekday - 1];
  final month = _months[local.month - 1];
  return '$day · ${local.day} $month'.toUpperCase();
}
