import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'auth_session.dart';

/// The place where the login is kept on the phone, so the user stays signed in
/// when the app is closed.
///
/// This is only the *shape* of the place (what we can ask it). The real one is
/// [SecureTokenStore]. A test uses a fake one that keeps the login in memory, so
/// no test touches the real storage of a phone.
abstract class TokenStore {
  /// The saved login, or `null` when there is none (or when it cannot be read).
  Future<AuthSession?> read();

  /// Saves the login. It replaces the old one.
  Future<void> write(AuthSession session);

  /// Removes the saved login (the user logged out).
  Future<void> clear();
}

/// Keeps the login in the secure storage of the phone: the Keystore of Android
/// (the data is encrypted with a key that never leaves the phone), the
/// Keychain of iOS, and in a browser an encrypted entry of the browser storage.
class SecureTokenStore implements TokenStore {
  SecureTokenStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  // The names of the two entries. Each token is saved under its own name.
  static const _accessKey = 'access_token';
  static const _refreshKey = 'refresh_token';

  @override
  Future<AuthSession?> read() async {
    try {
      final access = await _storage.read(key: _accessKey);
      final refresh = await _storage.read(key: _refreshKey);
      // One token alone is not a login (the app may have stopped between the
      // two writes).
      if (access == null || access.isEmpty) return null;
      if (refresh == null || refresh.isEmpty) return null;
      return AuthSession(accessToken: access, refreshToken: refresh);
    } catch (error) {
      // The storage cannot be read: for example the phone was restored from a
      // backup and the key is gone. A login that cannot be read is a login that
      // does not exist, so the user logs in again. We throw the broken data
      // away, so it does not fail again at every start.
      // (Never write the tokens here, only the error.)
      debugPrint('Saved login: it cannot be read ($error).');
      await _forgetQuietly();
      return null;
    }
  }

  @override
  Future<void> write(AuthSession session) async {
    await _storage.write(key: _accessKey, value: session.accessToken);
    await _storage.write(key: _refreshKey, value: session.refreshToken);
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
  }

  /// Removes everything, and ignores a failure (we are already in an error).
  Future<void> _forgetQuietly() async {
    try {
      await _storage.deleteAll();
    } catch (_) {
      // Nothing more to do.
    }
  }
}

/// The store that the app uses. A test puts a fake one (`overrideWithValue`).
final tokenStoreProvider = Provider<TokenStore>((ref) => SecureTokenStore());
