import 'package:app/core/api/api_client.dart';
import 'package:app/core/api/api_exception.dart';
import 'package:app/core/api/auth_interceptor.dart';
import 'package:app/data/auth_session.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/fake_http_adapter.dart';
import '../../helpers/pump_app.dart';

// The interceptor of the token (mini phase 1.13). The fake backend below acts
// like the real one: an access token is good until the test says it is old, and
// a refresh token is good **once** (the backend *rotates* it: it blocks the old
// one as soon as it is used). So a second refresh with the same token is
// refused, like for real, and a test fails if the app does it.

const _first = AuthSession(accessToken: 'access-1', refreshToken: 'refresh-1');

/// A login in memory, for the interceptor.
class _MemorySession implements SessionAccess {
  _MemorySession(this.login);

  AuthSession? login;
  int saves = 0;
  int clears = 0;

  @override
  Future<AuthSession?> read() async => login;

  @override
  Future<void> save(AuthSession session) async {
    saves++;
    login = session;
  }

  @override
  Future<void> clear() async {
    clears++;
    login = null;
  }
}

/// A Dio client with the interceptor, on the fake backend.
Dio _clientFor(FakeAuthBackend backend, _MemorySession session) {
  Dio make() => createDio(
    serverAddress: 'http://localhost:8000',
    clientInfo: fakeClientInfo,
    adapter: backend.adapter,
  );
  final dio = make();
  dio.interceptors.add(
    AuthInterceptor(dio: dio, refreshDio: make(), session: session),
  );
  return dio;
}

void main() {
  late FakeAuthBackend backend;

  setUp(() => backend = FakeAuthBackend());

  group('the token on every call', () {
    test('a call of a signed-in user carries the access token', () async {
      final dio = _clientFor(backend, _MemorySession(_first));

      await dio.get<void>('things/');

      expect(backend.log, ['GET things/ Bearer access-1']);
    });

    test('a signed-out user sends no token', () async {
      final dio = _clientFor(backend, _MemorySession(null));

      await dio
          .get<void>('things/')
          .catchError((_) => Response<void>(requestOptions: RequestOptions()));

      expect(backend.log, ['GET things/ -']);
    });

    test('the public calls never carry a token, even when signed in', () async {
      final dio = _clientFor(backend, _MemorySession(_first));
      // They are not about a token: any answer is fine here.
      backend.refreshAnswer = (_) async => jsonAnswer('{}', 200);

      for (final path in [
        'auth/register/',
        'auth/verify-email/',
        'auth/verification-status/',
        'auth/resend-verification/',
        'auth/login/',
        'auth/forgot-password/',
        'auth/reset-password/',
      ]) {
        await dio
            .post<void>(path, data: {})
            .catchError(
              (_) => Response<void>(requestOptions: RequestOptions()),
            );
      }

      expect(backend.log, hasLength(7));
      for (final call in backend.log) {
        expect(call, endsWith(' -'), reason: call);
      }
    });

    test('auth/social/ carries the token (it links an account)', () async {
      final dio = _clientFor(backend, _MemorySession(_first));

      await dio
          .post<void>('auth/social/', data: {})
          .catchError((_) => Response<void>(requestOptions: RequestOptions()));

      expect(backend.log.single, 'POST auth/social/ Bearer access-1');
    });

    test('a call with a query still counts as public', () async {
      final dio = _clientFor(backend, _MemorySession(_first));

      await dio
          .get<void>('auth/verify-email/?token=abc')
          .catchError((_) => Response<void>(requestOptions: RequestOptions()));

      expect(backend.log.single, endsWith(' -'));
    });
  });

  group('when the access token is too old (401)', () {
    test(
      'one refresh, the new tokens are saved, and the call is repeated',
      () async {
        backend.validAccess = 'access-0'; // the one of the user is old
        final session = _MemorySession(_first);
        final dio = _clientFor(backend, session);

        final response = await dio.get<Map<String, dynamic>>('things/');

        expect(response.statusCode, 200);
        expect(response.data, {'ok': true});
        // The call, the refresh with the OLD refresh token, the call again with
        // the NEW access token.
        expect(backend.log, [
          'GET things/ Bearer access-1',
          'POST auth/refresh/ -',
          'GET things/ Bearer access-2',
        ]);
        // The new refresh token is saved (the old one is blocked now).
        expect(
          session.login,
          const AuthSession(accessToken: 'access-2', refreshToken: 'refresh-2'),
        );
        expect(session.saves, 1);
        expect(session.clears, 0);
      },
    );

    test('a form (the profile photo) is repeated too, with a copy: its stream '
        'can be read only once', () async {
      backend.validAccess = 'access-0';
      final session = _MemorySession(_first);
      final dio = _clientFor(backend, session);

      final response = await dio.put<Map<String, dynamic>>(
        'things/',
        data: FormData.fromMap({
          'avatar': MultipartFile.fromBytes([1, 2, 3], filename: 'me.jpg'),
        }),
      );

      expect(response.statusCode, 200);
      expect(backend.log, [
        'PUT things/ Bearer access-1',
        'POST auth/refresh/ -',
        'PUT things/ Bearer access-2',
      ]);
    });

    test('5 calls that fail together make only 1 refresh', () async {
      backend.validAccess = 'access-0';
      final session = _MemorySession(_first);
      final dio = _clientFor(backend, session);

      final answers = await Future.wait([
        for (var i = 0; i < 5; i++) dio.get<Map<String, dynamic>>('things/$i/'),
      ]);

      // All 5 worked in the end.
      expect(answers.map((r) => r.statusCode), everyElement(200));
      // And the backend was asked once. (A second refresh with the same refresh
      // token would have been refused: `Token is blacklisted`.)
      expect(backend.refreshCalls, 1);
      expect(session.saves, 1);
      expect(session.clears, 0);
      expect(session.login!.refreshToken, 'refresh-2');
      // The 5 calls were repeated with the new token.
      final repeated = backend.log.where((c) => c.endsWith('Bearer access-2'));
      expect(repeated, hasLength(5));
    });

    test('a call that was sent with the old token but fails after the refresh '
        'does not make a second refresh', () async {
      backend.validAccess = 'access-0';
      final session = _MemorySession(_first);
      final dio = _clientFor(backend, session);

      // `slow` goes out with the old token, and its 401 comes late.
      final results = await Future.wait([
        dio.get<Map<String, dynamic>>('things/'),
        dio.get<Map<String, dynamic>>('things/slow/'),
      ]);

      expect(results.map((r) => r.statusCode), everyElement(200));
      expect(backend.refreshCalls, 1);
    });

    test('the next calls use the new token at once, with no refresh', () async {
      backend.validAccess = 'access-0';
      final session = _MemorySession(_first);
      final dio = _clientFor(backend, session);
      await dio.get<void>('things/');
      backend.log.clear();

      await dio.get<void>('things/other/');

      expect(backend.log, ['GET things/other/ Bearer access-2']);
      expect(backend.refreshCalls, 1);
    });

    test('a call is repeated once: a second 401 does not make a loop', () async {
      // The backend gives new tokens, but it does not accept them (a user that
      // was blocked, for example): the repeated call fails with 401 again.
      backend.validAccess = 'access-0';
      backend.refreshAnswer = (_) async =>
          jsonAnswer('{"access": "access-7", "refresh": "refresh-7"}', 200);
      final dio = _clientFor(backend, _MemorySession(_first));

      await expectLater(
        dio.get<void>('things/'),
        throwsA(
          isA<DioException>().having(
            (e) => e.response?.statusCode,
            'statusCode',
            401,
          ),
        ),
      );

      expect(backend.refreshCalls, 1);
      // call, refresh, call again, and nothing more.
      expect(backend.log, hasLength(3));
    });

    test(
      'the refresh call has the 3 headers of the app and no token',
      () async {
        backend.validAccess = 'access-0';
        final dio = _clientFor(backend, _MemorySession(_first));

        await dio.get<void>('things/');

        final refresh = backend.adapter.requests.singleWhere(
          (r) => r.path == 'auth/refresh/',
        );
        expect(refresh.headers['X-Client-Platform'], 'Android');
        expect(refresh.headers['X-Device-Model'], 'Pixel 8');
        expect(refresh.headers['X-App-Version'], '0.1.0');
        expect(refresh.headers.containsKey('Authorization'), isFalse);
        // The body is the refresh token of the user.
        expect(refresh.data, {'refresh': 'refresh-1'});
      },
    );

    test('an answer of the refresh without a new refresh token keeps the old '
        'one', () async {
      backend.validAccess = 'access-0';
      backend.refreshAnswer = (_) async {
        backend.validAccess = 'access-9';
        return jsonAnswer('{"access": "access-9"}', 200);
      };
      final session = _MemorySession(_first);
      final dio = _clientFor(backend, session);

      await dio.get<void>('things/');

      expect(
        session.login,
        const AuthSession(accessToken: 'access-9', refreshToken: 'refresh-1'),
      );
    });
  });

  group('when the backend refuses the refresh', () {
    test('a refresh token that is too old signs the user out', () async {
      backend.validAccess = 'access-0';
      backend.validRefresh = 'refresh-0'; // not the one of the user
      final session = _MemorySession(_first);
      final dio = _clientFor(backend, session);

      await expectLater(
        dio.get<void>('things/'),
        throwsA(
          isA<DioException>().having(
            (e) => e.response?.statusCode,
            'statusCode',
            401,
          ),
        ),
      );

      expect(session.login, isNull);
      expect(session.clears, 1);
      // The call is not repeated.
      expect(backend.log.where((c) => c.startsWith('GET')), hasLength(1));
    });

    test('5 calls and a refresh that is refused: 1 refresh, 1 sign out, 5 '
        'errors', () async {
      backend.validAccess = 'access-0';
      backend.validRefresh = 'refresh-0';
      final session = _MemorySession(_first);
      final dio = _clientFor(backend, session);

      final results = await Future.wait([
        for (var i = 0; i < 5; i++)
          dio
              .get<void>('things/$i/')
              .then<Object>((_) => 'ok')
              .catchError(
                (Object e) => (e as DioException).response!.statusCode!,
              ),
      ]);

      expect(results, everyElement(401));
      expect(backend.refreshCalls, 1);
      expect(session.clears, 1);
    });

    test('the error that the screen gets is "unauthorized"', () async {
      backend.validAccess = 'access-0';
      backend.validRefresh = 'refresh-0';
      final dio = _clientFor(backend, _MemorySession(_first));

      try {
        await dio.get<void>('things/');
        fail('the call should fail');
      } catch (error) {
        expect(ApiException.from(error).kind, ApiErrorKind.unauthorized);
      }
    });
  });

  group('when the backend cannot be asked', () {
    test('no network during the refresh: the user stays signed in, and the '
        'call fails with a network problem', () async {
      backend.validAccess = 'access-0';
      backend.refreshAnswer = (options) async =>
          throw DioException.connectionError(
            requestOptions: options,
            reason: 'The server went off (a fake, for the test).',
          );
      final session = _MemorySession(_first);
      final dio = _clientFor(backend, session);

      try {
        await dio.get<void>('things/');
        fail('the call should fail');
      } catch (error) {
        // The user must read "can't reach the server", not "log in again".
        expect(ApiException.from(error).kind, ApiErrorKind.noNetwork);
      }

      expect(session.login, _first);
      expect(session.clears, 0);
    });

    test('the next call after a failed refresh asks again', () async {
      backend.validAccess = 'access-0';
      var fail = true;
      backend.refreshAnswer = (options) async {
        if (fail) {
          throw DioException.connectionError(
            requestOptions: options,
            reason: 'off',
          );
        }
        backend.validAccess = 'access-5';
        backend.validRefresh = 'refresh-5';
        return jsonAnswer(
          '{"access": "access-5", "refresh": "refresh-5"}',
          200,
        );
      };
      final session = _MemorySession(_first);
      final dio = _clientFor(backend, session);
      await dio
          .get<void>('things/')
          .catchError((_) => Response<void>(requestOptions: RequestOptions()));
      expect(backend.refreshCalls, 1);

      fail = false; // the network is back
      final response = await dio.get<void>('things/');

      expect(response.statusCode, 200);
      expect(backend.refreshCalls, 2);
      expect(session.login!.accessToken, 'access-5');
    });

    for (final status in [429, 500, 503]) {
      test(
        'a refresh that answers $status does not sign the user out',
        () async {
          backend.validAccess = 'access-0';
          backend.refreshAnswer = (_) async =>
              jsonAnswer('{"detail": "no"}', status);
          final session = _MemorySession(_first);
          final dio = _clientFor(backend, session);

          await expectLater(
            dio.get<void>('things/'),
            throwsA(isA<DioException>()),
          );

          expect(session.login, _first);
          expect(session.clears, 0);
        },
      );
    }

    test(
      'an answer of the refresh without an access token is not a login',
      () async {
        backend.validAccess = 'access-0';
        backend.refreshAnswer = (_) async =>
            jsonAnswer('{"refresh": "refresh-2"}', 200);
        final session = _MemorySession(_first);
        final dio = _clientFor(backend, session);

        await expectLater(
          dio.get<void>('things/'),
          throwsA(isA<DioException>()),
        );

        expect(
          session.login,
          _first,
        ); // nothing was saved, nobody was signed out
        expect(session.saves, 0);
        expect(session.clears, 0);
      },
    );
  });

  group('the cases that are not a refresh', () {
    test('a 401 for a signed-out user is just an error', () async {
      final session = _MemorySession(null);
      final dio = _clientFor(backend, session);

      await expectLater(dio.get<void>('things/'), throwsA(isA<DioException>()));

      expect(backend.refreshCalls, 0);
    });

    test('a 401 on a public call (a wrong password) never refreshes', () async {
      final session = _MemorySession(_first);
      final dio = _clientFor(backend, session);

      // `auth/login/` answers 401 here, because the token of the test is not
      // sent (it is public) and the fake backend wants one.
      await expectLater(
        dio.post<void>('auth/login/', data: {}),
        throwsA(isA<DioException>()),
      );

      expect(backend.refreshCalls, 0);
      expect(session.clears, 0);
    });

    test('other errors pass unchanged (404, 500)', () async {
      final dio = createDio(
        serverAddress: 'http://localhost:8000',
        clientInfo: fakeClientInfo,
        adapter: FakeHttpAdapter.answers(404, '{"detail": "Not found."}'),
      );
      dio.interceptors.add(
        AuthInterceptor(
          dio: dio,
          refreshDio: dio,
          session: _MemorySession(_first),
        ),
      );

      await expectLater(
        dio.get<void>('events/x/'),
        throwsA(
          isA<DioException>().having(
            (e) => e.response?.statusCode,
            'statusCode',
            404,
          ),
        ),
      );
    });

    test(
      'a user who signed out while a call was on its way gets the error',
      () async {
        backend.validAccess = 'access-0';
        final session = _MemorySession(_first);
        final dio = _clientFor(backend, session);

        final call = dio.get<void>('things/slow/');
        await Future<void>.delayed(const Duration(milliseconds: 10));
        session.login = null; // the user logs out now

        await expectLater(call, throwsA(isA<DioException>()));
        expect(backend.refreshCalls, 0);
      },
    );
  });

  group('isPublicCall', () {
    RequestOptions at(String path) =>
        RequestOptions(path: path, baseUrl: 'http://localhost:8000/api/');

    test('the 8 public calls', () {
      for (final path in [
        'auth/register/',
        'auth/verify-email/',
        'auth/verification-status/',
        'auth/resend-verification/',
        'auth/login/',
        'auth/refresh/',
        'auth/forgot-password/',
        'auth/reset-password/',
      ]) {
        expect(isPublicCall(at(path)), isTrue, reason: path);
      }
    });

    test('all the others are not', () {
      for (final path in [
        'auth/me/',
        'auth/logout/',
        'auth/change-password/',
        'auth/social/',
        'things/',
        'events/',
        'playlists/1/tracks/',
      ]) {
        expect(isPublicCall(at(path)), isFalse, reason: path);
      }
    });
  });
}
