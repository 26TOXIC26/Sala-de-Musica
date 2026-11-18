import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_client.dart';

abstract final class ActionNames {
  static const appOpen = 'app.open';

  static const play = 'player.play';

  static const pause = 'player.pause';

  static const resume = 'player.resume';

  static const next = 'player.next';

  static const previous = 'player.previous';

  static const seek = 'player.seek';

  static const stop = 'player.stop';

  static const theme = 'settings.theme';

  static const server = 'settings.server';
}

abstract class ActionLog {
  const ActionLog();

  void log(String action, {String? detail});
}

class ApiActionLog extends ActionLog {
  ApiActionLog(this._dio);

  final Dio _dio;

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

class QuietActionLog extends ActionLog {
  const QuietActionLog();

  @override
  void log(String action, {String? detail}) {}
}

@visibleForTesting
ActionLog? debugActionLogOverride;

final actionLogProvider = Provider<ActionLog>((ref) {
  return debugActionLogOverride ?? ApiActionLog(ref.watch(dioProvider));
});

final appOpenLogProvider = Provider<void>((ref) {
  ref.read(actionLogProvider).log(ActionNames.appOpen);
});
