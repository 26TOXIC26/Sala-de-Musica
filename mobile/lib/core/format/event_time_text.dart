import 'dart:math' as math;

/// When an event starts, for the small text on a *Popular Tonight* card: `Live now`
/// (inside the time window, or no window at all), `Starts in 40m`, `Starts in 2h
/// 10m`, `Starts in 3d`, or `Ended`. [start] and [end] are the time window of the
/// event (`null` is "no limit"); [now] is the time to count from.
String startsInText({DateTime? start, DateTime? end, required DateTime now}) {
  if (end != null && now.isAfter(end)) return 'Ended';
  if (start == null || !start.isAfter(now)) return 'Live now';
  // At least one minute: "Starts in 0m" is never written.
  final minutes = math.max(1, start.difference(now).inMinutes);
  if (minutes < 60) return 'Starts in ${minutes}m';
  final hours = minutes ~/ 60;
  if (hours < 24) {
    final rest = minutes % 60;
    return rest == 0 ? 'Starts in ${hours}h' : 'Starts in ${hours}h ${rest}m';
  }
  return 'Starts in ${hours ~/ 24}d';
}

/// When an invitation starts, for the line with the small clock: `Tonight at 10:00
/// PM` (today, from 6 in the evening), `Today at 3:30 PM`, `Tomorrow at 9:00 AM`, or
/// `Oct 30 at 9:00 AM`. An event that has started (or has no window) says `Live
/// now`, and an event that is over says `Ended`. The day and the hour are the ones
/// of the phone.
String invitationTimeText({
  DateTime? start,
  DateTime? end,
  required DateTime now,
}) {
  if (end != null && now.isAfter(end)) return 'Ended';
  if (start == null || !start.isAfter(now)) return 'Live now';
  return '${dayWordText(start, now: now)} at ${timeOfDayText(start)}';
}

/// The day of [when], in one word, counted from [now] (the day and the hour are the
/// ones of the phone): `Tonight` (today, from 6 in the evening), `Today`,
/// `Tomorrow`, or the date, `Oct 30`.
String dayWordText(DateTime when, {required DateTime now}) {
  final day = when.toLocal();
  final today = now.toLocal();
  final days = _daysBetween(today, day);
  if (days == 0) return day.hour >= 18 ? 'Tonight' : 'Today';
  if (days == 1) return 'Tomorrow';
  return '${_months[day.month - 1]} ${day.day}';
}

/// How many days after the day of [start] an event closes, in a few characters:
/// `+1 Day`, `+3 Days`. `null` when it closes the same day (or before).
String? closeDayText(DateTime start, DateTime end) {
  final days = _daysBetween(start.toLocal(), end.toLocal());
  if (days <= 0) return null;
  return days == 1 ? '+1 Day' : '+$days Days';
}

/// The name of the weekday of [when]: `Sunday`. The day is the one of the phone.
String weekdayText(DateTime when) => _weekdays[when.toLocal().weekday - 1];

/// How long an event lasts, for the review page: `45 Minutes`, `1 Hour`, `5 Hours`,
/// `5 h 30 m`. [length] is rounded down to whole minutes; nothing or less is `0
/// Minutes`.
String durationText(Duration length) {
  final minutes = length.inMinutes < 0 ? 0 : length.inMinutes;
  if (minutes < 60) return minutes == 1 ? '1 Minute' : '$minutes Minutes';
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  if (rest != 0) return '$hours h $rest m';
  return hours == 1 ? '1 Hour' : '$hours Hours';
}

/// The hour on a 12 hours clock: `10:00 PM`, `9:05 AM`, `12:30 PM`, `12:00 AM`. The
/// hour is the one of the phone.
String timeOfDayText(DateTime time) {
  final local = time.toLocal();
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${local.hour < 12 ? 'AM' : 'PM'}';
}

/// The number of calendar days from the day of [from] to the day of [to].
int _daysBetween(DateTime from, DateTime to) {
  return DateTime(
    to.year,
    to.month,
    to.day,
  ).difference(DateTime(from.year, from.month, from.day)).inDays;
}

const _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];
