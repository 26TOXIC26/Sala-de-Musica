import 'package:app/core/clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// The clock of the app (mini phase 4.6): the real time, unless a test gives another.

void main() {
  test('is the real time by default', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final before = DateTime.now();
    final seen = container.read(clockProvider)();
    final after = DateTime.now();

    expect(seen.isBefore(before), isFalse);
    expect(seen.isAfter(after), isFalse);
  });

  test('a test can give a fixed time', () {
    final container = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(() => DateTime(2026, 10, 25, 20)),
      ],
    );
    addTearDown(container.dispose);

    expect(container.read(clockProvider)(), DateTime(2026, 10, 25, 20));
  });

  test('every call gives the time of that moment (it is a function)', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final clock = container.read(clockProvider);

    final first = clock();
    await Future<void>.delayed(const Duration(milliseconds: 5));
    final second = clock();

    expect(second.isAfter(first), isTrue);
  });
}
