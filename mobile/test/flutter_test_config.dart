import 'dart:async';

import 'package:app/data/action_log.dart';

/// Runs around the tests of every file of `test/` (`flutter test` finds this file by itself).
///
/// No test sends the log of an action by itself (`POST logs/`, see `ActionLog`): the actions of the app go
/// to a quiet log, so the fake backends see only the calls that a test is about. A test that looks at the
/// actions gives its own `actionLogProvider` (see `test/helpers/recording_action_log.dart`).
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  debugActionLogOverride = const QuietActionLog();
  await testMain();
}
