import 'dart:async';

import 'package:app/core/api/api_client.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:app/data/auth_controller.dart';
import 'package:app/data/auth_repository.dart';
import 'package:app/data/auth_session.dart';
import 'package:app/data/google_sign_in_service.dart';
import 'package:app/data/log_out.dart';
import 'package:app/data/token_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_backend.dart';
import '../helpers/fake_google_sign_in_service.dart';
import '../helpers/fake_http_adapter.dart';
import '../helpers/memory_token_store.dart';
import '../helpers/pump_app.dart';

// What the button *Log out* does (mini phase 2.2): cancel the login on the
// backend (`POST auth/logout/ {refresh}`), forget the Google account, and clear
// the login of the device. The user is always logged out on the device.

const _session = AuthSession(
  accessToken: 'access-1',
  refreshToken: 'refresh-1',
);

Future<({ProviderContainer container, MemoryTokenStore store})> _start({
  required HttpClientAdapter adapter,
  AuthSession? login = _session,
  GoogleSignInService? google,
}) async {
  final store = MemoryTokenStore(login);
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(await fakePreferences()),
      clientInfoProvider.overrideWithValue(fakeClientInfo),
      httpClientAdapterProvider.overrideWithValue(adapter),
      tokenStoreProvider.overrideWithValue(store),
      googleSignInServiceProvider.overrideWithValue(google),
    ],
  );
  addTearDown(container.dispose);
  await container.read(authControllerProvider.future);
  return (container: container, store: store);
}

void main() {
  group('a good log out', () {
    test(
      'sends the refresh token to POST auth/logout/, with the access token',
      () async {
        final backend = FakeAuthBackend();
        final app = await _start(adapter: backend.adapter);

        final result = await app.container.read(logOutProvider).run();

        expect(result, LogOutResult.done);
        expect(backend.log, ['POST auth/logout/ Bearer access-1']);
        expect(backend.logoutBodies, ['refresh-1']);
        // The backend blocked it: the same token cannot be used again.
        expect(backend.validRefresh, isNot('refresh-1'));
      },
    );

    test('clears the login of the device', () async {
      final app = await _start(adapter: FakeAuthBackend().adapter);

      await app.container.read(logOutProvider).run();

      expect(app.store.session, isNull);
      expect(app.container.read(authControllerProvider).value, isNull);
    });

    test('a user who is already signed out: no call, and it is done', () async {
      final backend = FakeAuthBackend();
      final app = await _start(adapter: backend.adapter, login: null);

      final result = await app.container.read(logOutProvider).run();

      expect(result, LogOutResult.done);
      expect(backend.log, isEmpty);
      expect(app.store.session, isNull);
    });
  });

  group('the login is cleared even when the backend does not help', () {
    test('no network: logged out here only', () async {
      final app = await _start(adapter: FakeHttpAdapter.down());

      final result = await app.container.read(logOutProvider).run();

      expect(result, LogOutResult.onlyHere);
      expect(app.store.session, isNull);
      expect(app.container.read(authControllerProvider).value, isNull);
    });

    test('a crash of the backend (500): logged out here only', () async {
      final app = await _start(
        adapter: FakeHttpAdapter.answers(
          500,
          '<h1>Server Error</h1>',
          'text/html',
        ),
      );

      final result = await app.container.read(logOutProvider).run();

      expect(result, LogOutResult.onlyHere);
      expect(app.store.session, isNull);
    });

    test('the refresh token was already dead (400): there is nothing left to '
        'cancel, so it is done', () async {
      final backend = FakeAuthBackend()..validRefresh = 'another-refresh';
      final app = await _start(adapter: backend.adapter);

      final result = await app.container.read(logOutProvider).run();

      expect(result, LogOutResult.done);
      expect(backend.logoutBodies, ['refresh-1']);
      expect(app.store.session, isNull);
    });

    test(
      'the whole login was dead (the renewal is refused too): it is done',
      () async {
        final backend = FakeAuthBackend()
          ..validAccess = 'another-access'
          ..validRefresh = 'another-refresh';
        final app = await _start(adapter: backend.adapter);

        final result = await app.container.read(logOutProvider).run();

        expect(result, LogOutResult.done);
        expect(app.store.session, isNull);
      },
    );

    test(
      'a storage that cannot be cleared does not stop the log out',
      () async {
        final store = BrokenTokenStore();
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(
              await fakePreferences(),
            ),
            clientInfoProvider.overrideWithValue(fakeClientInfo),
            httpClientAdapterProvider.overrideWithValue(FakeHttpAdapter.down()),
            tokenStoreProvider.overrideWithValue(store),
          ],
        );
        addTearDown(container.dispose);
        await container.read(authControllerProvider.future);
        await container.read(authControllerProvider.notifier).signIn(_session);

        await container.read(logOutProvider).run();

        expect(container.read(authControllerProvider).value, isNull);
      },
    );
  });

  group('an access token that is too old', () {
    test('the login is renewed on the way, and the NEW refresh token is the '
        'one that is cancelled', () async {
      // The backend accepts access-1 and refresh-1; the app has an old access
      // token. The call fails with 401, the interceptor renews the login
      // (refresh-1 is blocked, refresh-2 is made), and the repeated call carries
      // the old refresh token in its body: the backend refuses it.
      final backend = FakeAuthBackend();
      final app = await _start(
        adapter: backend.adapter,
        login: const AuthSession(
          accessToken: 'access-old',
          refreshToken: 'refresh-1',
        ),
      );

      final result = await app.container.read(logOutProvider).run();

      expect(result, LogOutResult.done);
      expect(backend.logoutBodies, ['refresh-1', 'refresh-2']);
      expect(backend.validRefresh, '(blocked by the log out)');
      expect(app.store.session, isNull);
    });

    test('the second try fails too: logged out here only', () async {
      final backend = FakeAuthBackend();
      final app = await _start(
        adapter: FakeHttpAdapter((options) async {
          if (options.path == 'auth/logout/' &&
              (options.data as Map)['refresh'] == 'refresh-2') {
            throw DioException.connectionError(
              requestOptions: options,
              reason: 'down',
            );
          }
          return backend.adapter.fetch(options, null, null);
        }),
        login: const AuthSession(
          accessToken: 'access-old',
          refreshToken: 'refresh-1',
        ),
      );

      final result = await app.container.read(logOutProvider).run();

      expect(result, LogOutResult.onlyHere);
      expect(app.store.session, isNull);
    });
  });

  group('Google', () {
    test('the Google account is forgotten, once', () async {
      final google = FakeGoogleSignInService();
      final app = await _start(
        adapter: FakeAuthBackend().adapter,
        google: google,
      );

      await app.container.read(logOutProvider).run();

      expect(google.signOutCalls, 1);
    });

    test('also when the backend cannot be told', () async {
      final google = FakeGoogleSignInService();
      final app = await _start(adapter: FakeHttpAdapter.down(), google: google);

      await app.container.read(logOutProvider).run();

      expect(google.signOutCalls, 1);
      expect(app.store.session, isNull);
    });

    test('a Google that fails does not stop the log out', () async {
      final google = FakeGoogleSignInService()
        ..signOutError = StateError('no network');
      final app = await _start(
        adapter: FakeAuthBackend().adapter,
        google: google,
      );

      final result = await app.container.read(logOutProvider).run();

      expect(result, LogOutResult.done);
      expect(app.store.session, isNull);
    });

    test('a Google that never answers is not waited for for ever', () async {
      final google = FakeGoogleSignInService()
        ..signOutWaits = Completer<void>();
      final app = await _start(
        adapter: FakeAuthBackend().adapter,
        google: google,
      );
      final logOut = LogOut(
        repository: app.container.read(authRepositoryProvider),
        auth: app.container.read(authControllerProvider.notifier),
        google: google,
        googleTimeout: const Duration(milliseconds: 50),
      );

      await logOut.run().timeout(const Duration(seconds: 2));

      expect(app.store.session, isNull);
    });

    test('without a Google client ID nothing is asked of Google', () async {
      final app = await _start(adapter: FakeAuthBackend().adapter);

      final result = await app.container.read(logOutProvider).run();

      expect(result, LogOutResult.done);
    });
  });
}
