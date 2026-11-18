import 'dart:async';

import 'package:app/data/auth_session.dart';
import 'package:app/data/token_store.dart';
import 'package:flutter/services.dart';

class MemoryTokenStore implements TokenStore {
  MemoryTokenStore([this.session]);

  AuthSession? session;

  int reads = 0;
  int writes = 0;
  int clears = 0;

  @override
  Future<AuthSession?> read() async {
    reads++;
    return session;
  }

  @override
  Future<void> write(AuthSession value) async {
    writes++;
    session = value;
  }

  @override
  Future<void> clear() async {
    clears++;
    session = null;
  }
}

class BrokenTokenStore implements TokenStore {
  @override
  Future<AuthSession?> read() async => throw PlatformException(code: 'broken');

  @override
  Future<void> write(AuthSession session) async =>
      throw PlatformException(code: 'broken');

  @override
  Future<void> clear() async => throw PlatformException(code: 'broken');
}

class HangingTokenStore implements TokenStore {
  @override
  Future<AuthSession?> read() => Completer<AuthSession?>().future;

  @override
  Future<void> write(AuthSession session) async {}

  @override
  Future<void> clear() async {}
}
