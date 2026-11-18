import 'dart:async';
import 'dart:typed_data';

import 'package:app/core/api/api_client.dart';
import 'package:app/core/offline/device_network.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import 'fake_auth_backend.dart' show jsonAnswer;
import 'pump_app.dart' show fakeClientInfo;

class FakeHealthServer implements HttpClientAdapter {
  bool there = true;

  int status = 200;

  final List<String> asked = [];

  final List<Uri> uris = [];

  int missed = 0;

  Completer<void>? holdAnswers;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final hold = holdAnswers;
    if (hold != null) await hold.future;
    if (!there) {
      missed++;
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'The server is away (a fake, for the test).',
      );
    }
    asked.add('${options.method} ${options.path}');
    uris.add(options.uri);
    return jsonAnswer('{"status": "ok"}', status);
  }

  @override
  void close({bool force = false}) {}

  List<Override> get overrides => [
    httpClientAdapterProvider.overrideWithValue(this),
    clientInfoProvider.overrideWithValue(fakeClientInfo),
  ];
}

class FakeDeviceNetwork implements DeviceNetwork {
  FakeDeviceNetwork({this.online = true});

  @override
  bool online;

  final StreamController<bool> _changes = StreamController<bool>.broadcast();

  int get listeners => _changes.hasListener ? 1 : 0;

  @override
  Stream<bool> get changes => _changes.stream;

  void turn({required bool on}) {
    online = on;
    _changes.add(on);
  }

  void changeQuietly({required bool on}) => online = on;

  @override
  void dispose() {
    unawaited(_changes.close());
  }

  Override get asOverride => deviceNetworkProvider.overrideWithValue(this);
}
