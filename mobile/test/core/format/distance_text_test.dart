import 'package:app/core/format/distance_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('under a kilometer: whole meters', () {
    expect(distanceText(0), '0 m');
    expect(distanceText(85), '85 m');
    expect(distanceText(85.4), '85 m');
    expect(distanceText(85.6), '86 m');
    expect(distanceText(999), '999 m');
  });

  test('from a kilometer: one digit after the point', () {
    expect(distanceText(1000), '1.0 km');
    expect(distanceText(1234), '1.2 km');
    expect(distanceText(3162.5), '3.2 km');
    expect(distanceText(9840), '9.8 km');
  });

  test('999.5 meters is already a kilometer (no "1000 m")', () {
    expect(distanceText(999.4), '999 m');
    expect(distanceText(999.5), '1.0 km');
  });

  test('from 10 km: whole kilometers', () {
    expect(distanceText(9950), '10 km');
    expect(distanceText(12345), '12 km');
    expect(distanceText(343556), '344 km');
    expect(distanceText(20015087), '20015 km');
  });

  test('a negative or unknown distance is 0 m', () {
    expect(distanceText(-5), '0 m');
    expect(distanceText(double.nan), '0 m');
  });
}
