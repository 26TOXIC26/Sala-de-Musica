import 'dart:async';

import 'package:app/core/clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// The clock of the app (mini phase 4.6): the real time, unless a test gives another.
// Since 4.16 the same file also has the wait: a real wait, unless a test gives another.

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

  group('the wait (4.16)', () {
    test('really waits for the time that it is asked', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final wait = container.read(waitProvider);

      final before = DateTime.now();
      await wait(const Duration(milliseconds: 60));
      final waited = DateTime.now().difference(before);

      expect(waited, greaterThanOrEqualTo(const Duration(milliseconds: 55)));
      expect(waited, lessThan(const Duration(seconds: 2)));
    });

    test('a test can give a wait that finishes when it says so', () async {
      final finish = Completer<void>();
      final asked = <Duration>[];
      final container = ProviderContainer(
        overrides: [
          waitProvider.overrideWithValue((time) {
            asked.add(time);
            return finish.future;
          }),
        ],
      );
      addTearDown(container.dispose);

      var done = false;
      unawaited(
        container.read(waitProvider)(const Duration(seconds: 30)).then((_) {
          done = true;
        }),
      );
      await pumpEventQueue();

      expect(asked, [const Duration(seconds: 30)]);
      expect(done, isFalse);
      finish.complete();
      await pumpEventQueue();
      expect(done, isTrue);
    });
  });
}
