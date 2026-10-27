import 'package:app/features/home/home_text.dart';
import 'package:flutter_test/flutter_test.dart';

// The words of the top of the Home page (mini phase 6.1).

void main() {
  group('greetingFor', () {
    test('the morning is from 5 to 11', () {
      expect(greetingFor(DateTime(2026, 10, 27, 5)), 'Good morning');
      expect(greetingFor(DateTime(2026, 10, 27, 11, 59)), 'Good morning');
    });

    test('the afternoon is from 12 to 17', () {
      expect(greetingFor(DateTime(2026, 10, 27, 12)), 'Good afternoon');
      expect(greetingFor(DateTime(2026, 10, 27, 17, 59)), 'Good afternoon');
    });

    test('the evening is from 18 to 4 (the night too)', () {
      expect(greetingFor(DateTime(2026, 10, 27, 18)), 'Good evening');
      expect(greetingFor(DateTime(2026, 10, 27, 23, 59)), 'Good evening');
      expect(greetingFor(DateTime(2026, 10, 27)), 'Good evening');
      expect(greetingFor(DateTime(2026, 10, 27, 4, 59)), 'Good evening');
    });

    test('the hour is the one of the phone', () {
      final utc = DateTime.utc(2026, 10, 27, 9);
      expect(greetingFor(utc), greetingFor(utc.toLocal()));
    });
  });

  group('firstName', () {
    test('is the first word of the name', () {
      expect(firstName('Maya Lin'), 'Maya');
      expect(firstName('abdelilah'), 'abdelilah');
      expect(firstName('  Sara   Chen '), 'Sara');
    });

    test('no name gives null', () {
      expect(firstName(null), isNull);
      expect(firstName(''), isNull);
      expect(firstName('   '), isNull);
    });
  });

  group('greetingLine', () {
    test('with a name: Good evening, Maya', () {
      expect(
        greetingLine(DateTime(2026, 10, 27, 20), 'Maya Lin'),
        'Good evening, Maya',
      );
    });

    test('without a name: the greeting only', () {
      expect(greetingLine(DateTime(2026, 10, 27, 9), null), 'Good morning');
      expect(greetingLine(DateTime(2026, 10, 27, 9), ' '), 'Good morning');
    });
  });

  group('dayLine', () {
    test('the day and the date in capital letters', () {
      expect(dayLine(DateTime(2026, 10, 27, 20)), 'TUESDAY · 27 OCTOBER');
      expect(dayLine(DateTime(2026, 11, 1, 8)), 'SUNDAY · 1 NOVEMBER');
      expect(dayLine(DateTime(2027, 1, 4, 8)), 'MONDAY · 4 JANUARY');
      expect(dayLine(DateTime(2026, 12, 31, 8)), 'THURSDAY · 31 DECEMBER');
    });

    test('every day of a week has its own name', () {
      final names = {
        for (var day = 26; day <= 32; day++)
          dayLine(DateTime(2026, 10, day, 12)).split(' · ').first,
      };
      expect(names, {
        'MONDAY',
        'TUESDAY',
        'WEDNESDAY',
        'THURSDAY',
        'FRIDAY',
        'SATURDAY',
        'SUNDAY',
      });
    });

    test('every month has its own name', () {
      final names = [
        for (var month = 1; month <= 12; month++)
          dayLine(DateTime(2026, month, 10, 12)).split(' ').last,
      ];
      expect(names, [
        'JANUARY',
        'FEBRUARY',
        'MARCH',
        'APRIL',
        'MAY',
        'JUNE',
        'JULY',
        'AUGUST',
        'SEPTEMBER',
        'OCTOBER',
        'NOVEMBER',
        'DECEMBER',
      ]);
    });
  });
}
