import 'package:app/core/format/event_time_text.dart';
import 'package:flutter_test/flutter_test.dart';

// The small texts about when an event starts (mini phase 4.6). The dates are written
// without a zone (the time of the phone), so the tests do not depend on the zone of
// the computer.

final _now = DateTime(2026, 10, 25, 20, 0);

void main() {
  group('startsInText', () {
    test('minutes: Starts in 40m', () {
      expect(
        startsInText(start: _now.add(const Duration(minutes: 40)), now: _now),
        'Starts in 40m',
      );
      expect(
        startsInText(start: _now.add(const Duration(minutes: 59)), now: _now),
        'Starts in 59m',
      );
    });

    test('less than a minute is one minute, never 0m', () {
      expect(
        startsInText(start: _now.add(const Duration(seconds: 20)), now: _now),
        'Starts in 1m',
      );
      expect(
        startsInText(start: _now.add(const Duration(minutes: 1)), now: _now),
        'Starts in 1m',
      );
    });

    test('hours, with the minutes that are left', () {
      expect(
        startsInText(start: _now.add(const Duration(hours: 1)), now: _now),
        'Starts in 1h',
      );
      expect(
        startsInText(
          start: _now.add(const Duration(hours: 2, minutes: 10)),
          now: _now,
        ),
        'Starts in 2h 10m',
      );
      expect(
        startsInText(
          start: _now.add(const Duration(hours: 23, minutes: 59)),
          now: _now,
        ),
        'Starts in 23h 59m',
      );
    });

    test('days', () {
      expect(
        startsInText(start: _now.add(const Duration(days: 1)), now: _now),
        'Starts in 1d',
      );
      expect(
        startsInText(
          start: _now.add(const Duration(days: 3, hours: 5)),
          now: _now,
        ),
        'Starts in 3d',
      );
    });

    test('Live now: no window, a start in the past, or a start right now', () {
      expect(startsInText(now: _now), 'Live now');
      expect(
        startsInText(start: _now.subtract(const Duration(hours: 2)), now: _now),
        'Live now',
      );
      expect(startsInText(start: _now, now: _now), 'Live now');
      expect(
        startsInText(
          start: _now.subtract(const Duration(hours: 2)),
          end: _now.add(const Duration(hours: 2)),
          now: _now,
        ),
        'Live now',
      );
    });

    test('Ended: after the end', () {
      expect(
        startsInText(
          start: _now.subtract(const Duration(hours: 5)),
          end: _now.subtract(const Duration(seconds: 1)),
          now: _now,
        ),
        'Ended',
      );
      expect(
        startsInText(end: _now.subtract(const Duration(days: 1)), now: _now),
        'Ended',
      );
    });

    test('an event that ends right now is still live', () {
      expect(startsInText(end: _now, now: _now), 'Live now');
    });
  });

  group('invitationTimeText', () {
    test('today in the evening: Tonight at 10:00 PM', () {
      expect(
        invitationTimeText(start: DateTime(2026, 10, 25, 22, 0), now: _now),
        'Tonight at 10:00 PM',
      );
      expect(
        invitationTimeText(
          start: DateTime(2026, 10, 25, 18, 5),
          now: DateTime(2026, 10, 25, 9),
        ),
        'Tonight at 6:05 PM',
      );
    });

    test('today before 6 in the evening: Today at 3:30 PM', () {
      expect(
        invitationTimeText(
          start: DateTime(2026, 10, 25, 15, 30),
          now: DateTime(2026, 10, 25, 9),
        ),
        'Today at 3:30 PM',
      );
      expect(
        invitationTimeText(
          start: DateTime(2026, 10, 25, 17, 59),
          now: DateTime(2026, 10, 25, 9),
        ),
        'Today at 5:59 PM',
      );
    });

    test('tomorrow: Tomorrow at 9:00 AM', () {
      expect(
        invitationTimeText(start: DateTime(2026, 10, 26, 9, 0), now: _now),
        'Tomorrow at 9:00 AM',
      );
    });

    test('later: the month, the day and the time', () {
      expect(
        invitationTimeText(start: DateTime(2026, 10, 30, 9, 5), now: _now),
        'Oct 30 at 9:05 AM',
      );
      expect(
        invitationTimeText(start: DateTime(2027, 1, 2, 0, 0), now: _now),
        'Jan 2 at 12:00 AM',
      );
      expect(
        invitationTimeText(start: DateTime(2026, 12, 31, 12, 30), now: _now),
        'Dec 31 at 12:30 PM',
      );
    });

    test('the midnight after today is tomorrow, not tonight', () {
      expect(
        invitationTimeText(start: DateTime(2026, 10, 26, 0, 30), now: _now),
        'Tomorrow at 12:30 AM',
      );
    });

    test(
      'Live now when it has started (or has no window); Ended when it is over',
      () {
        expect(invitationTimeText(now: _now), 'Live now');
        expect(
          invitationTimeText(
            start: _now.subtract(const Duration(hours: 1)),
            now: _now,
          ),
          'Live now',
        );
        expect(
          invitationTimeText(
            start: _now.subtract(const Duration(hours: 3)),
            end: _now.subtract(const Duration(hours: 1)),
            now: _now,
          ),
          'Ended',
        );
      },
    );

    test('the 12 hours clock: noon, midnight and the hours after', () {
      String at(int hour) =>
          invitationTimeText(start: DateTime(2026, 11, 20, hour, 0), now: _now);
      expect(at(0), 'Nov 20 at 12:00 AM');
      expect(at(1), 'Nov 20 at 1:00 AM');
      expect(at(11), 'Nov 20 at 11:00 AM');
      expect(at(12), 'Nov 20 at 12:00 PM');
      expect(at(13), 'Nov 20 at 1:00 PM');
      expect(at(23), 'Nov 20 at 11:00 PM');
    });
  });

  test('every month has its three letters', () {
    final names = [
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
    // A day that is not today or tomorrow, in each month of the next year.
    for (var month = 1; month <= 12; month++) {
      expect(
        invitationTimeText(start: DateTime(2027, month, 15, 10, 0), now: _now),
        '${names[month - 1]} 15 at 10:00 AM',
        reason: 'month $month',
      );
    }
  });

  group('dayWordText', () {
    test('today in the evening is Tonight, before 6 it is Today', () {
      expect(dayWordText(DateTime(2026, 10, 25, 22), now: _now), 'Tonight');
      expect(dayWordText(DateTime(2026, 10, 25, 18), now: _now), 'Tonight');
      expect(dayWordText(DateTime(2026, 10, 25, 17, 59), now: _now), 'Today');
      expect(dayWordText(DateTime(2026, 10, 25, 3), now: _now), 'Today');
    });

    test('the day after is Tomorrow, later days are the date', () {
      expect(dayWordText(DateTime(2026, 10, 26, 20), now: _now), 'Tomorrow');
      expect(dayWordText(DateTime(2026, 10, 27, 20), now: _now), 'Oct 27');
      expect(dayWordText(DateTime(2027, 1, 2, 20), now: _now), 'Jan 2');
    });

    test(
      'it counts calendar days, not hours: 11 PM to 1 AM is the next day',
      () {
        final late = DateTime(2026, 10, 25, 23, 30);

        expect(dayWordText(DateTime(2026, 10, 26, 1), now: late), 'Tomorrow');
        expect(
          dayWordText(DateTime(2026, 10, 25, 23, 59), now: late),
          'Tonight',
        );
      },
    );

    test('a day in the past is the date too', () {
      expect(dayWordText(DateTime(2026, 10, 20, 20), now: _now), 'Oct 20');
    });
  });

  group('closeDayText', () {
    final start = DateTime(2026, 10, 25, 20);

    test('the same day: nothing', () {
      expect(closeDayText(start, DateTime(2026, 10, 25, 23, 59)), isNull);
    });

    test('the next day: +1 Day (also when it is only a few hours later)', () {
      expect(closeDayText(start, DateTime(2026, 10, 26, 1)), '+1 Day');
      expect(
        closeDayText(
          DateTime(2026, 10, 25, 23, 30),
          DateTime(2026, 10, 26, 0, 30),
        ),
        '+1 Day',
      );
    });

    test('more days: +N Days', () {
      expect(closeDayText(start, DateTime(2026, 10, 27, 1)), '+2 Days');
      expect(closeDayText(start, DateTime(2026, 11, 4, 1)), '+10 Days');
    });

    test('before the start: nothing', () {
      expect(closeDayText(start, DateTime(2026, 10, 24, 22)), isNull);
    });
  });

  group('timeOfDayText', () {
    test('the 12 hours clock', () {
      expect(timeOfDayText(DateTime(2026, 1, 1, 0, 0)), '12:00 AM');
      expect(timeOfDayText(DateTime(2026, 1, 1, 9, 5)), '9:05 AM');
      expect(timeOfDayText(DateTime(2026, 1, 1, 12, 30)), '12:30 PM');
      expect(timeOfDayText(DateTime(2026, 1, 1, 20, 0)), '8:00 PM');
      expect(timeOfDayText(DateTime(2026, 1, 1, 23, 59)), '11:59 PM');
    });
  });

  group('weekdayText (4.11)', () {
    test('the name of the weekday, Monday to Sunday', () {
      // 19 to 25 October 2026 is Monday to Sunday.
      const names = [
        'Monday',
        'Tuesday',
        'Wednesday',
        'Thursday',
        'Friday',
        'Saturday',
        'Sunday',
      ];
      for (var i = 0; i < 7; i++) {
        expect(weekdayText(DateTime(2026, 10, 19 + i, 21)), names[i]);
      }
    });

    test('the day of the phone, not another zone', () {
      expect(weekdayText(DateTime(2026, 10, 25, 0, 30)), 'Sunday');
      expect(weekdayText(DateTime(2026, 10, 25, 23, 59)), 'Sunday');
    });
  });

  group('durationText (4.11)', () {
    test('under an hour: minutes', () {
      expect(durationText(const Duration(minutes: 45)), '45 Minutes');
      expect(durationText(const Duration(minutes: 1)), '1 Minute');
      expect(durationText(Duration.zero), '0 Minutes');
    });

    test('whole hours: Hour or Hours', () {
      expect(durationText(const Duration(hours: 1)), '1 Hour');
      expect(durationText(const Duration(hours: 5)), '5 Hours');
      expect(durationText(const Duration(hours: 26)), '26 Hours');
    });

    test('hours and minutes: 5 h 30 m', () {
      expect(durationText(const Duration(hours: 5, minutes: 30)), '5 h 30 m');
      expect(durationText(const Duration(hours: 1, minutes: 1)), '1 h 1 m');
    });

    test('seconds are cut, and a negative length is nothing', () {
      expect(
        durationText(const Duration(minutes: 59, seconds: 59)),
        '59 Minutes',
      );
      expect(durationText(const Duration(hours: -2)), '0 Minutes');
    });
  });
}
