import 'dart:async';

import 'package:app/core/api/api_client.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:app/core/offline/server_reachability.dart';
import 'package:app/data/auth_controller.dart';
import 'package:app/data/auth_session.dart';
import 'package:app/data/login_status.dart';
import 'package:app/data/token_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_backend.dart';
import '../helpers/fake_http_adapter.dart';
import '../helpers/memory_token_store.dart';
import '../helpers/pump_app.dart';

// The status of the login (mini phase 1.14): `checking` while the app reads the
// saved login and asks the backend if it still works, then `signedIn` or
// `signedOut`. The check runs once, at the start.

const _first = AuthSession(accessToken: 'access-1', refreshToken: 'refresh-1');
const _renewed = AuthSession(
  accessToken: 'access-2',
  refreshToken: 'refresh-2',
);

/// The app at its start: a container, the place where the login is saved, and
/// the list of every status that the router would see.
class _App {
  _App(this.container, this.store, this.seen);

  final ProviderContainer container;
  final MemoryTokenStore store;
  final List<LoginStatus> seen;

  /// Waits until the app knows if the user is signed in (the status is not
  /// `checking` any more). It only looks at the status, like the router does:
  /// it must not start the check by itself. (Riverpod tells its listeners a
  /// moment after a value changed, so we let the event queue run.)
  Future<void> checked() async {
    final giveUp = DateTime.now().add(const Duration(seconds: 3));
    while (container.read(loginStatusProvider) == LoginStatus.checking &&
        DateTime.now().isBefore(giveUp)) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    await pumpEventQueue();
  }

  Future<void> signIn(AuthSession session) async {
    await container.read(authControllerProvider.notifier).signIn(session);
    await pumpEventQueue();
  }

  Future<void> signOut() async {
    await container.read(authControllerProvider.notifier).signOut();
    await pumpEventQueue();
  }
}

Future<_App> _start({
  AuthSession? saved,
  required HttpClientAdapter adapter,
}) async {
  final store = MemoryTokenStore(saved);
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(await fakePreferences()),
      clientInfoProvider.overrideWithValue(fakeClientInfo),
      httpClientAdapterProvider.overrideWithValue(adapter),
      tokenStoreProvider.overrideWithValue(store),
      // The strip of the connection is not what this test is about: a call that fails is not followed by
      // the question *are you there?* (`GET health/`), so the test counts only its own calls.
      announceConnectionProvider.overrideWithValue(false),
    ],
  );
  addTearDown(container.dispose);

  // What the router does: watch the status.
  final seen = <LoginStatus>[];
  container.listen(loginStatusProvider, (_, next) => seen.add(next));
  seen.add(container.read(loginStatusProvider));
  return _App(container, store, seen);
}

/// A backend whose old access token is `access-0`: the saved login is refused
/// once, and a refresh gives `access-2` and `refresh-2`.
FakeAuthBackend _backendWithOldToken() {
  return FakeAuthBackend()..validAccess = 'access-0';
}

void main() {
  test('at the very start the status is checking', () async {
    final app = await _start(adapter: FakeHttpAdapter.down());

    expect(app.seen, [LoginStatus.checking]);
    await app.checked();
  });

  group('no saved login', () {
    test('the user is signed out, and the backend is not asked', () async {
      final adapter = FakeHttpAdapter.down();
      final app = await _start(adapter: adapter);

      await app.checked();

      expect(app.seen, [LoginStatus.checking, LoginStatus.signedOut]);
      expect(adapter.requests, isEmpty);
    });
  });

  group('a saved login', () {
    test('the app waits for the backend, and then the user is signed in', () async {
      final answer = Completer<ResponseBody>();
      final adapter = FakeHttpAdapter((options) => answer.future);
      final app = await _start(saved: _first, adapter: adapter);

      // The saved login is read and the call goes out, but nobody answers yet.
      await pumpEventQueue();
      expect(adapter.requests, hasLength(1));
      expect(app.container.read(loginStatusProvider), LoginStatus.checking);

      answer.complete(jsonAnswer('{"id": "a3b3"}', 200));
      await app.checked();

      expect(app.seen, [LoginStatus.checking, LoginStatus.signedIn]);
    });

    test(
      'the check is GET auth/me/ with the token of the saved login',
      () async {
        final backend = FakeAuthBackend();
        final app = await _start(saved: _first, adapter: backend.adapter);

        await app.checked();

        expect(backend.log, ['GET auth/me/ Bearer access-1']);
        expect(app.container.read(loginStatusProvider), LoginStatus.signedIn);
        expect(app.store.session, _first);
      },
    );

    test(
      'an old access token is renewed on the way: still signed in',
      () async {
        final backend = _backendWithOldToken();
        final app = await _start(saved: _first, adapter: backend.adapter);

        await app.checked();

        expect(app.seen, [LoginStatus.checking, LoginStatus.signedIn]);
        expect(backend.refreshCalls, 1);
        expect(backend.log, [
          'GET auth/me/ Bearer access-1', // refused
          'POST auth/refresh/ -',
          'GET auth/me/ Bearer access-2', // repeated with the new token
        ]);
        // The new tokens are saved, not the old ones.
        expect(app.store.session, _renewed);
        expect(app.container.read(authControllerProvider).value, _renewed);
      },
    );

    test('a refresh token that the backend refuses: signed out', () async {
      final backend = _backendWithOldToken()
        ..refreshAnswer = (options) async {
          return jsonAnswer('{"detail": "Token is blacklisted"}', 401);
        };
      final app = await _start(saved: _first, adapter: backend.adapter);

      await app.checked();

      expect(app.seen, [LoginStatus.checking, LoginStatus.signedOut]);
      // The saved login is gone, so the next start has no login.
      expect(app.store.session, isNull);
      expect(app.container.read(authControllerProvider).value, isNull);
    });

    test(
      'a login that is refused again after a good refresh: signed out',
      () async {
        // For example the account was removed: the refresh works, but the new
        // token is refused too. The interceptor repeats the call only once, and
        // the check then ends the login.
        final backend = _backendWithOldToken()
          ..refreshAnswer = (options) async {
            return jsonAnswer(
              '{"access": "access-unknown", "refresh": "refresh-2"}',
              200,
            );
          };
        final app = await _start(saved: _first, adapter: backend.adapter);

        await app.checked();

        expect(backend.refreshCalls, 1);
        expect(app.seen, [LoginStatus.checking, LoginStatus.signedOut]);
        expect(app.store.session, isNull);
      },
    );
  });

  group('the backend cannot be asked: the login is kept, the status says unreachable (6.5)', () {
    test('no network', () async {
      final adapter = FakeHttpAdapter.down();
      final app = await _start(saved: _first, adapter: adapter);

      await app.checked();

      expect(app.seen, [LoginStatus.checking, LoginStatus.unreachable]);
      expect(adapter.requests, hasLength(1));
      expect(app.store.session, _first);
      expect(app.store.clears, 0);
    });

    test('too slow (a time-out)', () async {
      final adapter = FakeHttpAdapter((options) async {
        throw DioException.connectionTimeout(
          timeout: const Duration(seconds: 5),
          requestOptions: options,
        );
      });
      final app = await _start(saved: _first, adapter: adapter);

      await app.checked();

      expect(app.seen, [LoginStatus.checking, LoginStatus.unreachable]);
      expect(app.store.session, _first);
    });

    test('Try again (a new check): the status stays unreachable while it runs, '
        'then signed in when the server answers', () async {
      var up = false;
      final second = Completer<void>();
      final adapter = FakeHttpAdapter((options) async {
        if (!up) {
          throw DioException.connectionError(
            requestOptions: options,
            reason: 'off',
          );
        }
        await second.future;
        return ResponseBody.fromString(
          '{}',
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });
      final app = await _start(saved: _first, adapter: adapter);
      await app.checked();
      expect(app.container.read(loginStatusProvider), LoginStatus.unreachable);

      up = true;
      app.container.invalidate(loginCheckProvider);
      // The check runs again: no splash (not `checking`), the page stays.
      await pumpEventQueue();
      expect(app.container.read(loginCheckProvider).isLoading, isTrue);
      expect(app.container.read(loginStatusProvider), LoginStatus.unreachable);

      second.complete();
      await pumpEventQueue();
      expect(app.container.read(loginStatusProvider), LoginStatus.signedIn);
      expect(app.seen, [
        LoginStatus.checking,
        LoginStatus.unreachable,
        LoginStatus.signedIn,
      ]);
      expect(adapter.requests, hasLength(2));
    });

    test('Try again with the server still off: still unreachable', () async {
      final adapter = FakeHttpAdapter.down();
      final app = await _start(saved: _first, adapter: adapter);
      await app.checked();

      app.container.invalidate(loginCheckProvider);
      await app.container.read(loginCheckProvider.future);
      await pumpEventQueue();

      expect(app.container.read(loginStatusProvider), LoginStatus.unreachable);
      expect(adapter.requests, hasLength(2));
      expect(app.store.session, _first);
    });

    test('a crash of the backend (500) is an answer: signed in', () async {
      final adapter = FakeHttpAdapter.answers(
        500,
        '<h1>Server Error (500)</h1>',
        'text/html',
      );
      final app = await _start(saved: _first, adapter: adapter);

      await app.checked();

      expect(app.seen, [LoginStatus.checking, LoginStatus.signedIn]);
      expect(app.store.session, _first);
    });
  });

  group('after the start', () {
    test(
      'a log in and a log out change the status, with no new check',
      () async {
        final adapter = FakeHttpAdapter.down();
        final app = await _start(adapter: adapter);
        await app.checked();

        await app.signIn(_first);
        await app.signOut();
        await app.signIn(_first);

        expect(app.seen, [
          LoginStatus.checking,
          LoginStatus.signedOut,
          LoginStatus.signedIn,
          LoginStatus.signedOut,
          LoginStatus.signedIn,
        ]);
        // The check is for the saved login at the start. A user who logs in has
        // just proved who they are.
        expect(adapter.requests, isEmpty);
      },
    );

    test(
      'a login that the app ends during the check is signed out at once',
      () async {
        // The call hangs, but another part of the app ends the login.
        final answer = Completer<ResponseBody>();
        final app = await _start(
          saved: _first,
          adapter: FakeHttpAdapter((options) => answer.future),
        );
        await pumpEventQueue();
        expect(app.container.read(loginStatusProvider), LoginStatus.checking);

        await app.signOut();

        expect(app.container.read(loginStatusProvider), LoginStatus.signedOut);
        answer.complete(jsonAnswer('{}', 200));
        await app.checked();
        expect(app.container.read(loginStatusProvider), LoginStatus.signedOut);
      },
    );
  });
}
