import 'package:app/data/auth_session.dart';
import 'package:app/data/token_store.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

// `SecureTokenStore` is tested on a fake secure storage (the one that the
// package gives for tests), so nothing touches the real Keystore.

const _session = AuthSession(
  accessToken: 'access-1',
  refreshToken: 'refresh-1',
);

/// A storage that fails at everything, and counts the calls to `deleteAll`.
class _BrokenStorage implements FlutterSecureStorage {
  int deleteAllCalls = 0;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #deleteAll) {
      deleteAllCalls++;
      return Future<void>.value();
    }
    throw PlatformException(code: 'broken', message: 'Failed to unwrap key');
  }
}

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('nothing saved: there is no login', () async {
    expect(await SecureTokenStore().read(), isNull);
  });

  test('what is written can be read', () async {
    final store = SecureTokenStore();

    await store.write(_session);

    expect(await store.read(), _session);
  });

  test('a new store on the same storage reads what the first one wrote '
      '(the app was closed and opened again)', () async {
    await SecureTokenStore().write(_session);

    expect(await SecureTokenStore().read(), _session);
  });

  test('writing again replaces the login', () async {
    final store = SecureTokenStore();
    await store.write(_session);

    const newer = AuthSession(
      accessToken: 'access-2',
      refreshToken: 'refresh-2',
    );
    await store.write(newer);

    expect(await store.read(), newer);
  });

  test('clear removes the login', () async {
    final store = SecureTokenStore();
    await store.write(_session);

    await store.clear();

    expect(await store.read(), isNull);
  });

  test('clear with nothing saved is fine', () async {
    await SecureTokenStore().clear();
  });

  test('one token alone is not a login', () async {
    FlutterSecureStorage.setMockInitialValues({'access_token': 'access-1'});
    expect(await SecureTokenStore().read(), isNull);

    FlutterSecureStorage.setMockInitialValues({'refresh_token': 'refresh-1'});
    expect(await SecureTokenStore().read(), isNull);
  });

  test('empty tokens are not a login', () async {
    FlutterSecureStorage.setMockInitialValues({
      'access_token': '',
      'refresh_token': '',
    });

    expect(await SecureTokenStore().read(), isNull);
  });

  test('a storage that fails gives no login, and the broken data is thrown '
      'away', () async {
    final storage = _BrokenStorage();

    final login = await SecureTokenStore(storage).read();

    expect(login, isNull);
    expect(storage.deleteAllCalls, 1);
  });
}
