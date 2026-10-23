import 'package:app/core/format/time_ago.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.utc(2026, 10, 23, 12);

  String ago(Duration age) => timeAgo(now.subtract(age), now: now);

  test('under a minute is "Just now", and so is a time in the future', () {
    expect(ago(Duration.zero), 'Just now');
    expect(ago(const Duration(seconds: 59)), 'Just now');
    expect(timeAgo(now.add(const Duration(hours: 2)), now: now), 'Just now');
  });

  test('minutes: from 1 to 59', () {
    expect(ago(const Duration(minutes: 1)), '1m ago');
    expect(ago(const Duration(minutes: 59, seconds: 59)), '59m ago');
  });

  test('hours: from 1 to 23', () {
    expect(ago(const Duration(minutes: 60)), '1h ago');
    expect(ago(const Duration(hours: 2, minutes: 30)), '2h ago');
    expect(ago(const Duration(hours: 23, minutes: 59)), '23h ago');
  });

  test('days: from 1 to 6', () {
    expect(ago(const Duration(hours: 24)), '1d ago');
    expect(ago(const Duration(days: 6, hours: 23)), '6d ago');
  });

  test('weeks: from 1 to 4', () {
    expect(ago(const Duration(days: 7)), '1w ago');
    expect(ago(const Duration(days: 20)), '2w ago');
    expect(ago(const Duration(days: 29)), '4w ago');
  });

  test('months, then years', () {
    expect(ago(const Duration(days: 30)), '1mo ago');
    expect(ago(const Duration(days: 364)), '12mo ago');
    expect(ago(const Duration(days: 365)), '1y ago');
    expect(ago(const Duration(days: 800)), '2y ago');
  });

  test('a time that is not known is an empty text', () {
    expect(timeAgo(null, now: now), '');
  });
}
