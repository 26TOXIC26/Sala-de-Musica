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
  final when = start.toLocal();
  final today = now.toLocal();
  final time = _clock(when);
  final days = DateTime(
    when.year,
    when.month,
    when.day,
  ).difference(DateTime(today.year, today.month, today.day)).inDays;
  if (days == 0) return when.hour >= 18 ? 'Tonight at $time' : 'Today at $time';
  if (days == 1) return 'Tomorrow at $time';
  return '${_months[when.month - 1]} ${when.day} at $time';
}

/// `10:00 PM`, `9:05 AM`, `12:30 PM`, `12:00 AM`.
String _clock(DateTime time) {
  final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
  final minute = time.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${time.hour < 12 ? 'AM' : 'PM'}';
}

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
