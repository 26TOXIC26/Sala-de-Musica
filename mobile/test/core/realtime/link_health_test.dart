import 'dart:async';

import 'package:app/core/realtime/link_health.dart';
import 'package:flutter/foundation.dart' show FlutterError;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// The health of the live links (mini phase 6.5): the one Reconnecting… pill of the app
// shows while at least one link is lost.

void main() {
  late LinkHealth health;
  late int tells;

  setUp(() {
    health = LinkHealth();
    tells = 0;
    health.addListener(() => tells++);
  });

  tearDown(() => health.dispose());

  test(
    'a lost link: anyLost, and the listeners are told a moment later',
    () async {
      final link = Object();
      health.report(link, lost: true);

      expect(health.anyLost, isTrue);
      expect(tells, 0);
      await pumpEventQueue();
      expect(tells, 1);
    },
  );

  test('the same news twice is told once', () async {
    final link = Object();
    health.report(link, lost: true);
    health.report(link, lost: true);
    await pumpEventQueue();
    expect(tells, 1);

    health.report(link, lost: false);
    health.report(link, lost: false);
    await pumpEventQueue();
    expect(tells, 2);
    expect(health.anyLost, isFalse);
  });

  test('two links: lost while one of them is lost', () async {
    final room = Object();
    final playlist = Object();
    health
      ..report(room, lost: true)
      ..report(playlist, lost: true)
      ..report(room, lost: false);

    expect(health.anyLost, isTrue);
    health.report(playlist, lost: false);
    expect(health.anyLost, isFalse);
  });

  test(
    'a link that was never lost and says it is live: nothing to tell',
    () async {
      health.report(Object(), lost: false);
      await pumpEventQueue();

      expect(tells, 0);
      expect(health.anyLost, isFalse);
    },
  );

  test('nothing is told after it is disposed', () async {
    final other = LinkHealth();
    var told = 0;
    other.addListener(() => told++);
    other.report(Object(), lost: true);
    other.dispose();

    await pumpEventQueue();
    expect(told, 0);
  });

  test('it tells in a microtask, not at once (a link may stop while pages are built)', () async {
    final told = Completer<void>();
    health.addListener(() {
      if (!told.isCompleted) told.complete();
    });
    health.report(Object(), lost: true);

    expect(told.isCompleted, isFalse);
    await told.future;
  });

  test('the health of the app is disposed with the app', () {
    final container = ProviderContainer();
    final health = container.read(linkHealthProvider);
    container.dispose();

    // A `ChangeNotifier` that is used after `dispose` throws a `FlutterError` (Flutter 3.47) or a
    // `StateError` (Flutter 3.50): both say that it is disposed.
    expect(
      () => health.addListener(() {}),
      throwsA(anyOf(isA<FlutterError>(), isA<StateError>())),
    );
  });
}
