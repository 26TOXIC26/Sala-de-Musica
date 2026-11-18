import 'package:dio/dio.dart';

import '../../data/auth_session.dart';

abstract class SessionAccess {
  Future<AuthSession?> read();

  Future<void> save(AuthSession session);

  Future<void> clear();
}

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

bool isPublicCall(RequestOptions options) {
  final path = options.uri.path;
  return _publicPaths.any(path.endsWith);
}

class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this.dio,
    required this.refreshDio,
    required this.session,
  });

  final Dio dio;

  final Dio refreshDio;

  final SessionAccess session;

  Future<_Refresh>? _running;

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

    options.extra[_repeated] = true;
    final body = options.data;
    if (body is FormData) options.data = body.clone();
    try {
      handler.resolve(await dio.fetch<dynamic>(options));
    } on DioException catch (second) {
      handler.next(second);
    }
  }

  String? _tokenOf(RequestOptions options) {
    final header = options.headers['Authorization'];
    if (header is! String || !header.startsWith('Bearer ')) return null;
    return header.substring('Bearer '.length);
  }

  Future<_Refresh> _freshLogin(String usedToken) async {
    final current = await session.read();
    if (current == null) return const _Refresh.dead();
    if (current.accessToken != usedToken) return _Refresh.ok(current);

    return _running ??= _refreshNow(current)
        .whenComplete(() => _running = null);
  }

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
        refreshToken: refresh is String && refresh.isNotEmpty
            ? refresh
            : current.refreshToken,
      );
      await session.save(login);
      return _Refresh.ok(login);
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 400 || status == 401 || status == 403) {
        await session.clear();
        return const _Refresh.dead();
      }
      return _Refresh.failed(error);
    }
  }
}

class _Refresh {
  const _Refresh.ok(AuthSession this.login) : problem = null;
  const _Refresh.dead() : login = null, problem = null;
  const _Refresh.failed(DioException this.problem) : login = null;

  final AuthSession? login;

  final DioException? problem;
}
