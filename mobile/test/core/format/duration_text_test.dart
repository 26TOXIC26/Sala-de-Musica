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
}
