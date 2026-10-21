import 'dart:async';

import 'package:app/data/auth_session.dart';
import 'package:app/data/token_store.dart';
import 'package:flutter/services.dart';

/// A token store for tests: the login stays in memory (nothing is saved on a
/// disk), and every call is counted.
class MemoryTokenStore implements TokenStore {
  MemoryTokenStore([this.session]);

  /// What is "saved" now.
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

/// A store that fails at everything (a broken storage of the phone).
class BrokenTokenStore implements TokenStore {
  @override
  Future<AuthSession?> read() async => throw PlatformException(code: 'broken');

  @override
  Future<void> write(AuthSession session) async =>
      throw PlatformException(code: 'broken');

  @override
  Future<void> clear() async => throw PlatformException(code: 'broken');
}

/// A store that never answers when we read (a storage that is stuck).
class HangingTokenStore implements TokenStore {
  @override
  Future<AuthSession?> read() => Completer<AuthSession?>().future;

  @override
  Future<void> write(AuthSession session) async {}

  @override
  Future<void> clear() async {}
}
