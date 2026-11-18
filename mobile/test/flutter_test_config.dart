import 'dart:async';

import 'package:app/data/action_log.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  debugActionLogOverride = const QuietActionLog();
  await testMain();
}
