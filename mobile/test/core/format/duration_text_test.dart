import 'package:app/core/format/duration_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('minutes and two digits of seconds', () {
    expect(durationText(369), '6:09');
    expect(durationText(320), '5:20');
    expect(durationText(225), '3:45');
    expect(durationText(429), '7:09');
  });

  test(
    'under a minute: 0 minutes, and a lone digit of seconds gets a zero',
    () {
      expect(durationText(30), '0:30');
      expect(durationText(5), '0:05');
      expect(durationText(0), '0:00');
    },
  );

  test('exactly on a minute', () {
    expect(durationText(60), '1:00');
    expect(durationText(600), '10:00');
  });

  test('more than an hour is counted in minutes (nothing is cut)', () {
    expect(durationText(4503), '75:03');
  });

  test('a negative length is 0:00', () {
    expect(durationText(-5), '0:00');
  });

  group('durationShare', () {
    test('is the part divided by the whole', () {
      expect(durationShare(Duration.zero, const Duration(seconds: 30)), 0);
      expect(
        durationShare(const Duration(seconds: 15), const Duration(seconds: 30)),
        0.5,
      );
      expect(
        durationShare(const Duration(seconds: 30), const Duration(seconds: 30)),
        1,
      );
      // Milliseconds count too.
      expect(
        durationShare(
          const Duration(milliseconds: 7500),
          const Duration(seconds: 30),
        ),
        0.25,
      );
    });

    test('a part outside of the whole is cut to 0 or 1', () {
      expect(
        durationShare(const Duration(seconds: 45), const Duration(seconds: 30)),
        1,
      );
      expect(
        durationShare(const Duration(seconds: -3), const Duration(seconds: 30)),
        0,
      );
    });

    test('a whole that is not known gives 0 (never a division by 0)', () {
      expect(durationShare(const Duration(seconds: 5), Duration.zero), 0);
      expect(durationShare(Duration.zero, Duration.zero), 0);
      expect(
        durationShare(const Duration(seconds: 5), const Duration(seconds: -1)),
        0,
      );
    });
  });

  group('longDurationText (a playlist in words)', () {
    test('hours and minutes: 1 hr 42 min', () {
      expect(longDurationText(6120), '1 hr 42 min');
      expect(longDurationText(3600 * 3 + 12 * 60), '3 hr 12 min');
    });

    test('hours with a few minutes (1 to 4) keep the minutes', () {
      expect(longDurationText(3600 + 60), '1 hr 1 min');
      expect(longDurationText(3600 + 180), '1 hr 3 min');
      expect(longDurationText(3600 + 240), '1 hr 4 min');
    });

    test('whole hours have no minutes, and under an hour has no hours', () {
      expect(longDurationText(7200), '2 hr');
      expect(longDurationText(42 * 60), '42 min');
    });

    test('rounds to the nearest minute (30 seconds go up)', () {
      expect(longDurationText(6120 + 29), '1 hr 42 min');
      expect(longDurationText(6120 + 30), '1 hr 43 min');
      expect(longDurationText(3600 - 29), '1 hr');
    });

    test('a length under a minute is 1 min, nothing at all is 0 min', () {
      expect(longDurationText(1), '1 min');
      expect(longDurationText(29), '1 min');
      expect(longDurationText(0), '0 min');
      expect(longDurationText(-60), '0 min');
    });
  });

  group('shortDurationText (the cards of the grid)', () {
    test('2h 10m, 3h, 42m', () {
      expect(shortDurationText(2 * 3600 + 10 * 60), '2h 10m');
      expect(shortDurationText(3 * 3600), '3h');
      expect(shortDurationText(42 * 60), '42m');
      expect(shortDurationText(3 * 3600 + 48 * 60), '3h 48m');
    });

    test('hours with a few minutes (1 to 4) keep the minutes', () {
      expect(shortDurationText(3600 + 60), '1h 1m');
      expect(shortDurationText(3600 + 180), '1h 3m');
    });

    test('rounds like the long one, and small or missing lengths', () {
      expect(shortDurationText(6120 + 30), '1h 43m');
      expect(shortDurationText(10), '1m');
      expect(shortDurationText(0), '0m');
      expect(shortDurationText(-1), '0m');
    });
  });
}
