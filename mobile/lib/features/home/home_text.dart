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

String greetingFor(DateTime now) {
  final hour = now.toLocal().hour;
  if (hour >= 5 && hour < 12) return 'Good morning';
  if (hour >= 12 && hour < 18) return 'Good afternoon';
  return 'Good evening';
}

String? firstName(String? name) {
  final words = (name ?? '').trim().split(RegExp(r'\s+'));
  return words.first.isEmpty ? null : words.first;
}

String greetingLine(DateTime now, String? name) {
  final first = firstName(name);
  return first == null ? greetingFor(now) : '${greetingFor(now)}, $first';
}

String dayLine(DateTime now) {
  final local = now.toLocal();
  final day = _days[local.weekday - 1];
  final month = _months[local.month - 1];
  return '$day · ${local.day} $month'.toUpperCase();
}
