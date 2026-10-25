import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The time now. A page asks this instead of `DateTime.now()`, so a test can give a
/// fixed time (`clockProvider.overrideWithValue(() => DateTime(2026, 10, 25, 20))`).
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
