import 'dart:async';
import 'dart:typed_data';

import 'package:app/core/api/api_client.dart';
import 'package:app/core/offline/device_network.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import 'fake_auth_backend.dart' show jsonAnswer;
import 'pump_app.dart' show fakeClientInfo;

/// A fake server that only answers *are you there?* (`GET /api/health/`), behind a switch. It is
/// for the tests of the connection (bonus VI.4, *Offline Mode*) that have no use for a whole backend.
class FakeHealthServer implements HttpClientAdapter {
  /// `true`: the server answers. `false`: nobody answers (a connection error, as with no network).
  bool there = true;

  /// What it answers while it is there (an older backend that does not know the address says 404).
  int status = 200;

  /// The calls that reached it (`GET health/`).
  final List<String> asked = [];

  /// The full address of each of those calls.
  final List<Uri> uris = [];

  /// The calls that did not find the server there.
  int missed = 0;

  /// Waits before it answers (a slow server), when set.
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

  /// Put these in the `overrides` of a test: the fake server and what the app says about itself.
  List<Override> get overrides => [
    httpClientAdapterProvider.overrideWithValue(this),
    clientInfoProvider.overrideWithValue(fakeClientInfo),
  ];
}

/// The network of the device, for a test: it starts online, and the test turns it off and on.
class FakeDeviceNetwork implements DeviceNetwork {
  FakeDeviceNetwork({this.online = true});

  @override
  bool online;

  final StreamController<bool> _changes = StreamController<bool>.broadcast();

  /// How many times something listened to it.
  int get listeners => _changes.hasListener ? 1 : 0;

  @override
  Stream<bool> get changes => _changes.stream;

  /// The network goes ([on] `false`) or comes back (`true`), and the device says so.
  void turn({required bool on}) {
    online = on;
    _changes.add(on);
  }

  /// The network changes and the device says nothing (a browser tab that slept).
  void changeQuietly({required bool on}) => online = on;

  @override
  void dispose() {
    unawaited(_changes.close());
  }

  /// Put this in the `overrides` of a test. (Not called `override`: that name would hide the
  /// `@override` of this class.)
  Override get asOverride => deviceNetworkProvider.overrideWithValue(this);
}
