import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_client.dart';

/// The names of the actions that the app writes in the log by itself: the same list as the backend
/// (`backend/apps/audit_logs/actions.py`; the backend refuses a name that it does not know).
abstract final class ActionNames {
  /// The app was opened (or the page was loaded again in a browser).
  static const appOpen = 'app.open';

  /// The user started a song.
  static const play = 'player.play';

  /// The user paused the song.
  static const pause = 'player.pause';

  /// The user played the paused song again.
  static const resume = 'player.resume';

  /// The user skipped to the next song.
  static const next = 'player.next';

  /// The user went back to the song before (or to the start of the song).
  static const previous = 'player.previous';

  /// The user moved inside the song.
  static const seek = 'player.seek';

  /// The user stopped a song that was still loading.
  static const stop = 'player.stop';

  /// The user changed the look of the app.
  static const theme = 'settings.theme';

  /// The user saved another address of the server.
  static const server = 'settings.server';
}

/// Writes in the log of the backend an action of the user that makes **no call of its own**: the player
/// plays the previews itself (play, pause, the next song...), and the look and the address of the server
/// are settings of the phone. Every other action is already a call of the API, and the backend logs every
/// call. So **every action of the app is in the log** with the platform, the device and the version of
/// the app (subject V.6): the three headers go with every call (`client_info.dart`).
abstract class ActionLog {
  const ActionLog();

  /// Logs [action] (one of [ActionNames]), with a [detail] for the person who reads the log (the song,
  /// the new look...). It never waits and never fails.
  void log(String action, {String? detail});
}

/// The log of the app: `POST logs/ {action, detail}`, sent at once and not waited for. A log that cannot
/// be sent (no network, a server that refuses it) is dropped: it is not worth a queue or a message.
class ApiActionLog extends ActionLog {
  ApiActionLog(this._dio);

  final Dio _dio;

  /// The longest detail that the backend takes.
  static const maxDetail = 200;

  @override
  void log(String action, {String? detail}) {
    final text = detail == null
        ? ''
        : (detail.length > maxDetail ? detail.substring(0, maxDetail) : detail);
    unawaited(
      _dio
          .post<Object?>(
            'logs/',
            data: {'action': action, if (text.isNotEmpty) 'detail': text},
          )
          .then<void>(
            (_) {},
            onError: (Object error) =>
                debugPrint('The action $action was not logged: $error'),
          ),
    );
  }
}

/// A log that keeps nothing: what the tests use (see `test/flutter_test_config.dart`).
class QuietActionLog extends ActionLog {
  const QuietActionLog();

  @override
  void log(String action, {String? detail}) {}
}

/// When it is set, [actionLogProvider] gives it instead of the real log: the tests set a [QuietActionLog]
/// for every test (`test/flutter_test_config.dart`), so that no test sends a request by itself; a test
/// that looks at the actions overrides [actionLogProvider].
@visibleForTesting
ActionLog? debugActionLogOverride;

/// The log of the actions of the app (see [ActionLog]). It follows the address of the server.
final actionLogProvider = Provider<ActionLog>((ref) {
  return debugActionLogOverride ?? ApiActionLog(ref.watch(dioProvider));
});

/// Logs [ActionNames.appOpen] once, when the app starts (`MusicRoomApp` listens to it).
final appOpenLogProvider = Provider<void>((ref) {
  // Read, not watched: a new address of the server does not open the app again.
  ref.read(actionLogProvider).log(ActionNames.appOpen);
});
