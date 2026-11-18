import 'dart:typed_data';

import 'package:app/core/api/api_client.dart';
import 'package:app/data/action_log.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/recording_action_log.dart';

// The actions of the app that make no call of their own are written in the log of the backend
// (`POST logs/`, subject V.6: *any action on the mobile application must generate logs*).

/// A server that keeps every call (or fails, like a server that cannot be reached).
class _Server implements HttpClientAdapter {
  final List<RequestOptions> calls = [];
  bool down = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls.add(options);
    if (down) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'The server is down.',
      );
    }
    return ResponseBody.fromString(
      '{"message": "The action is in the log."}',
      201,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

({ApiActionLog log, _Server server}) _log() {
  final server = _Server();
  final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8000/api/'))
    ..httpClientAdapter = server;
  return (log: ApiActionLog(dio), server: server);
}

void main() {
  group('the log of the app (POST logs/)', () {
    test('an action is one call, with its name and its detail', () async {
      final it = _log();

      it.log.log(ActionNames.pause, detail: 'Get Lucky - Daft Punk');
      await pumpEventQueue();

      expect(it.server.calls, hasLength(1));
      final call = it.server.calls.single;
      expect(call.method, 'POST');
      expect(call.path, 'logs/');
      expect(call.data, {
        'action': 'player.pause',
        'detail': 'Get Lucky - Daft Punk',
      });
    });

    test('with no detail the call has none', () async {
      final it = _log();

      it.log.log(ActionNames.appOpen);
      it.log.log(ActionNames.next, detail: '');
      await pumpEventQueue();

      expect(it.server.calls.map((call) => call.data), [
        {'action': 'app.open'},
        {'action': 'player.next'},
      ]);
    });

    test(
      'a detail longer than the backend takes is cut to 200 letters',
      () async {
        final it = _log();

        it.log.log(ActionNames.play, detail: 'x' * 250);
        await pumpEventQueue();

        final data = it.server.calls.single.data as Map<String, Object?>;
        expect(data['detail'], 'x' * ApiActionLog.maxDetail);
        expect(ApiActionLog.maxDetail, 200);
      },
    );

    test(
      'a server that cannot be reached: the action is dropped, nothing fails',
      () async {
        final it = _log()..server.down = true;

        expect(() => it.log.log(ActionNames.resume), returnsNormally);
        await pumpEventQueue();

        expect(it.server.calls, hasLength(1));
      },
    );

    test('the names are the ones of the backend', () {
      expect(
        [
          ActionNames.appOpen,
          ActionNames.play,
          ActionNames.pause,
          ActionNames.resume,
          ActionNames.next,
          ActionNames.previous,
          ActionNames.seek,
          ActionNames.stop,
          ActionNames.theme,
          ActionNames.server,
        ],
        [
          'app.open',
          'player.play',
          'player.pause',
          'player.resume',
          'player.next',
          'player.previous',
          'player.seek',
          'player.stop',
          'settings.theme',
          'settings.server',
        ],
      );
    });
  });

  group('the provider', () {
    test('in the tests the log is quiet (test/flutter_test_config.dart)', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(actionLogProvider), isA<QuietActionLog>());
    });

    test(
      'in the app it sends the actions with the client of the app',
      () async {
        final saved = debugActionLogOverride;
        debugActionLogOverride = null;
        addTearDown(() => debugActionLogOverride = saved);
        final server = _Server();
        final container = ProviderContainer(
          overrides: [
            dioProvider.overrideWithValue(
              Dio(BaseOptions(baseUrl: 'http://localhost:8000/api/'))
                ..httpClientAdapter = server,
            ),
          ],
        );
        addTearDown(container.dispose);

        final log = container.read(actionLogProvider);
        log.log(ActionNames.theme, detail: 'light');
        await pumpEventQueue();

        expect(log, isA<ApiActionLog>());
        expect(server.calls.single.data, {
          'action': 'settings.theme',
          'detail': 'light',
        });
      },
    );

    test('the opening of the app is logged once', () {
      final log = RecordingActionLog();
      final container = ProviderContainer(overrides: [log.asOverride]);
      addTearDown(container.dispose);

      container.listen(appOpenLogProvider, (previous, next) {});
      container.read(appOpenLogProvider);

      expect(log.names, ['app.open']);
      expect(log.actions.single.detail, isNull);
    });
  });
}
