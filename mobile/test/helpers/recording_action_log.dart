import 'package:app/data/action_log.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

typedef LoggedAction = ({String action, String? detail});

class RecordingActionLog extends ActionLog {
  final List<LoggedAction> actions = [];

  List<String> get names => [for (final action in actions) action.action];

  Override get asOverride => actionLogProvider.overrideWithValue(this);

  @override
  void log(String action, {String? detail}) =>
      actions.add((action: action, detail: detail));
}
