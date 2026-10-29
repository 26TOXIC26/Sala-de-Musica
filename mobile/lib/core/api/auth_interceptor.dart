import 'package:dio/dio.dart';

import '../../data/auth_session.dart';

/// What the interceptor needs to know about the login of the user: read it, save
/// a new one, and forget it. (The real one is the `AuthController`; a test gives
/// a simple fake.)
abstract class SessionAccess {
  /// The login now, or `null` when the user is signed out.
  Future<AuthSession?> read();

  /// Saves a new login (after a refresh).
  Future<void> save(AuthSession session);

  /// The login is dead (the backend refused to refresh it): sign out.
  Future<void> clear();
}

/// The calls that do not carry a token (plan.md 3.1). They are for people who
/// are not signed in, and **an old token makes them fail with 401**.
///
/// `auth/social/` is not in the list on purpose: without a login it is a log in
/// (no token to send), and with a login it links an account to the user (the
/// token is needed).
const List<String> _publicPaths = [
  '/auth/register/',
  '/auth/verify-email/',
  '/auth/verification-status/',
  '/auth/resend-verification/',
  '/auth/login/',
  '/auth/refresh/',
  '/auth/forgot-password/',
  '/auth/reset-password/',
];

/// Is this call one of the public ones?
bool isPublicCall(RequestOptions options) {
  final path = options.uri.path;
  return _publicPaths.any(path.endsWith);
}

/// Puts the token on every call, and renews it when the backend says it is too
/// old.
///
/// An *interceptor* is a helper that sees every call of a Dio client, before it
/// goes out (`onRequest`) and when it fails (`onError`).
///
/// **On the way out:** a call that is not public gets
/// `Authorization: Bearer <access token>`, if the user is signed in.
///
/// **When a call fails with 401** (the access token lives 60 minutes):
///
/// 1. We ask `POST auth/refresh/` for a new login. **Only one refresh runs at a
///    time**, even when 5 calls fail together: they all wait for the same answer.
///    This matters because the backend *rotates* the refresh token: it blocks the
///    old one as soon as it is used, so a second refresh with the same token
///    would be refused and would sign the user out for nothing.
/// 2. The answer has a **new refresh token**. We save it with the new access
///    token.
/// 3. We repeat the failed call, **once**, with the new token.
///
/// If the backend says no to the refresh (the refresh token is too old or was
/// blocked), the login is dead, so we sign the user out. If the backend does not
/// answer at all (no network, a crash), we keep the login: the user may only be
/// offline, and the call fails with the network problem.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this.dio,
    required this.refreshDio,
    required this.session,
  });

  /// The client that this interceptor is on. It repeats a failed call.
  final Dio dio;

  /// Another client for `POST auth/refresh/`, **without** this interceptor (a
  /// refresh must not ask for a refresh).
  final Dio refreshDio;

  /// Where the login is read, saved and removed.
  final SessionAccess session;

  /// The refresh that is running now, if there is one. All the calls that fail
  /// together wait for this same answer.
  Future<_Refresh>? _running;

  /// A mark on a call that we already repeated, so that it is never repeated
  /// twice.
  static const String _repeated = 'authRepeated';

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!isPublicCall(options)) {
      final login = await session.read();
      if (login != null) {
        options.headers['Authorization'] = 'Bearer ${login.accessToken}';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final usedToken = _tokenOf(options);

    // Only a 401 on a call that carried a token, that is not public and that we
    // did not repeat yet, is a case for a refresh.
    final isOldToken =
        err.response?.statusCode == 401 &&
        usedToken != null &&
        !isPublicCall(options) &&
        options.extra[_repeated] != true;
    if (!isOldToken) {
      handler.next(err);
      return;
    }

    final refresh = await _freshLogin(usedToken);
    if (refresh.login == null) {
      // The login is dead (we signed out), or we could not ask. In the second
      // case the user needs to know that it is a network problem, and not that
      // the token is old.
      handler.next(
        refresh.problem == null
            ? err
            : DioException(
                requestOptions: options,
                type: refresh.problem!.type,
                error: refresh.problem!.error,
              ),
      );
      return;
    }

    // Repeat the call, once. `onRequest` puts the new token on it.
    options.extra[_repeated] = true;
    // A form (the profile photo) can be read only once: the first try used it up, so the
    // repeat sends a copy.
    final body = options.data;
    if (body is FormData) options.data = body.clone();
    try {
      handler.resolve(await dio.fetch<dynamic>(options));
    } on DioException catch (second) {
      handler.next(second);
    }
  }

  /// The token that a call carried (without the word `Bearer`), or `null`.
  String? _tokenOf(RequestOptions options) {
    final header = options.headers['Authorization'];
    if (header is! String || !header.startsWith('Bearer ')) return null;
    return header.substring('Bearer '.length);
  }

  /// The login to use after a 401 on a call that carried [usedToken].
  Future<_Refresh> _freshLogin(String usedToken) async {
    final current = await session.read();
    // Signed out in the meantime: nothing to renew.
    if (current == null) return const _Refresh.dead();
    // The login changed while this call was on its way: another call already
    // renewed it. Use that one, do not ask again.
    if (current.accessToken != usedToken) return _Refresh.ok(current);

    // One refresh for everybody. (`??=` means: only if there is none yet. There
    // is no `await` between the check and the line, so two calls cannot both
    // start one.)
    return _running ??= _refreshNow(current)
        .whenComplete(() => _running = null);
  }

  /// Asks the backend for a new login.
  Future<_Refresh> _refreshNow(AuthSession current) async {
    try {
      final response = await refreshDio.post<Object?>(
        'auth/refresh/',
        data: {'refresh': current.refreshToken},
      );
      final body = response.data;
      final access = body is Map ? body['access'] : null;
      final refresh = body is Map ? body['refresh'] : null;
      if (access is! String || access.isEmpty) {
        // A 200 without a token: we cannot use it, and we cannot say that the
        // login is dead.
        return _Refresh.failed(
          DioException(
            requestOptions: response.requestOptions,
            type: DioExceptionType.unknown,
            error: 'The answer of the refresh has no access token.',
          ),
        );
      }
      final login = AuthSession(
        accessToken: access,
        // The backend gives a new refresh token each time. If one day it does
        // not, the old one is still the one to use.
        refreshToken: refresh is String && refresh.isNotEmpty
            ? refresh
            : current.refreshToken,
      );
      await session.save(login);
      return _Refresh.ok(login);
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 400 || status == 401 || status == 403) {
        // The backend says no: the refresh token is too old, or was blocked.
        // The login is dead.
        await session.clear();
        return const _Refresh.dead();
      }
      // No answer, a crash, too many tries (429)...: we do not know. Keep the
      // login for later.
      return _Refresh.failed(error);
    }
  }
}

/// The result of a refresh: a new login, a dead login, or a problem.
class _Refresh {
  const _Refresh.ok(AuthSession this.login) : problem = null;
  const _Refresh.dead() : login = null, problem = null;
  const _Refresh.failed(DioException this.problem) : login = null;

  /// The new login, when it worked.
  final AuthSession? login;

  /// Why we could not ask (the login is kept), when it did not work and the
  /// login is not dead.
  final DioException? problem;
}
