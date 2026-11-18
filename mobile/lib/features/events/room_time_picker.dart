import 'package:flutter/material.dart';

Future<DateTime?> pickRoomTime(
  BuildContext context, {
  required DateTime initial,
  required DateTime firstDay,
}) async {
  final first = DateTime(firstDay.year, firstDay.month, firstDay.day);
  final day = DateTime(initial.year, initial.month, initial.day);
  final date = await showDatePicker(
    context: context,
    initialDate: day.isBefore(first) ? first : day,
    firstDate: first,
    lastDate: DateTime(first.year + 1, first.month, first.day),
  );
  if (date == null || !context.mounted) return null;
  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(initial),
  );
  if (time == null) return null;
  return DateTime(date.year, date.month, date.day, time.hour, time.minute);
}
