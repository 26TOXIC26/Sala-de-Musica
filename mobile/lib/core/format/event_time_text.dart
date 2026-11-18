import 'dart:math' as math;

String startsInText({DateTime? start, DateTime? end, required DateTime now}) {
  if (end != null && now.isAfter(end)) return 'Ended';
  if (start == null || !start.isAfter(now)) return 'Live now';
  final minutes = math.max(1, start.difference(now).inMinutes);
  if (minutes < 60) return 'Starts in ${minutes}m';
  final hours = minutes ~/ 60;
  if (hours < 24) {
    final rest = minutes % 60;
    return rest == 0 ? 'Starts in ${hours}h' : 'Starts in ${hours}h ${rest}m';
  }
  return 'Starts in ${hours ~/ 24}d';
}

String invitationTimeText({
  DateTime? start,
  DateTime? end,
  required DateTime now,
}) {
  if (end != null && now.isAfter(end)) return 'Ended';
  if (start == null || !start.isAfter(now)) return 'Live now';
  return '${dayWordText(start, now: now)} at ${timeOfDayText(start)}';
}

String dayWordText(DateTime when, {required DateTime now}) {
  final day = when.toLocal();
  final today = now.toLocal();
  final days = _daysBetween(today, day);
  if (days == 0) return day.hour >= 18 ? 'Tonight' : 'Today';
  if (days == 1) return 'Tomorrow';
  return '${_months[day.month - 1]} ${day.day}';
}

String? closeDayText(DateTime start, DateTime end) {
  final days = _daysBetween(start.toLocal(), end.toLocal());
  if (days <= 0) return null;
  return days == 1 ? '+1 Day' : '+$days Days';
}

String weekdayText(DateTime when) => _weekdays[when.toLocal().weekday - 1];

String durationText(Duration length) {
  final minutes = length.inMinutes < 0 ? 0 : length.inMinutes;
  if (minutes < 60) return minutes == 1 ? '1 Minute' : '$minutes Minutes';
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  if (rest != 0) return '$hours h $rest m';
  return hours == 1 ? '1 Hour' : '$hours Hours';
}

String timeOfDayText(DateTime time) {
  final local = time.toLocal();
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${local.hour < 12 ? 'AM' : 'PM'}';
}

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
