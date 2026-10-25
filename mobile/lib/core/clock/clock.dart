import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The time now. A page asks this instead of `DateTime.now()`, so a test can give a
/// fixed time (`clockProvider.overrideWithValue(() => DateTime(2026, 10, 25, 20))`).
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Waits for a time. A page or a controller that must wait (before it tries again, for
/// example) asks this instead of `Future.delayed`, so a test can give a fake one that
/// finishes when the test says so, and writes down how long it was asked to wait.
final waitProvider = Provider<Future<void> Function(Duration)>(
  (ref) =>
      (duration) => Future<void>.delayed(duration),
);
