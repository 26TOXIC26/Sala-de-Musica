import 'package:app/data/action_log.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

/// One action that the app logged.
typedef LoggedAction = ({String action, String? detail});

/// An [ActionLog] that keeps the actions, for a test that looks at them.
class RecordingActionLog extends ActionLog {
  /// Every action, in order.
  final List<LoggedAction> actions = [];

  /// The names of the actions, in order.
  List<String> get names => [for (final action in actions) action.action];

  /// The override that gives this log to the app.
  Override get asOverride => actionLogProvider.overrideWithValue(this);

  @override
  void log(String action, {String? detail}) =>
      actions.add((action: action, detail: detail));
}
