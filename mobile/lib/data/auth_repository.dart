import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_client.dart';
import '../core/api/api_exception.dart';
import 'auth_session.dart';
import 'linked_accounts.dart';
import 'pending_verification.dart';

class AuthRepository {
  AuthRepository(this._dio);

  final Dio _dio;

  Future<PendingVerification> register({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final sentEmail = cleanEmail(email);

    final response = await _post('auth/register/', {
      'email': sentEmail,
      'password': password,
      'display_name': displayName.trim(),
    });
    return PendingVerification(
      email: _savedEmail(response.data) ?? sentEmail,
      waitToken: _waitToken(response.data),
    );
  }

  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    final response = await _post('auth/login/', {
      'email': cleanEmail(email),
      'password': password,
    });
    final session = AuthSession.fromAnswer(response.data);
    if (session == null) {
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return session;
  }

  Future<void> forgotPassword(String email) async {
    await _post('auth/forgot-password/', {'email': cleanEmail(email)});
  }

  Future<void> resetPassword({
    required String code,
    required String newPassword,
  }) async {
    await _post('auth/reset-password/', {
      'token': code.trim(),
      'new_password': newPassword,
    });
  }

  Future<AuthSession?> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final response = await _post('auth/change-password/', {
      'old_password': currentPassword,
      'new_password': newPassword,
    });
    return AuthSession.fromAnswer(response.data);
  }

  Future<AuthSession> socialLogin({
    required String provider,
    required String token,
  }) async {
    final response = await _post('auth/social/', {
      'provider': provider,
      'token': token,
    });
    final session = AuthSession.fromAnswer(response.data);
    if (session == null) {
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return session;
  }

  Future<LinkedAccounts> linkSocial({
    required String provider,
    required String token,
  }) async {
    final response = await _post('auth/social/', {
      'provider': provider,
      'token': token,
    });
    final body = response.data;
    if (body is! Map || body['tokens'] != null || body['user'] is! Map) {
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return LinkedAccounts.fromUser(body['user']);
  }

  Future<LinkedAccounts> fetchLinkedAccounts() async {
    try {
      final response = await _dio.get<Object?>('auth/me/');
      return LinkedAccounts.fromUser(response.data);
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  Future<void> logout({required String refreshToken}) async {
    await _post('auth/logout/', {'refresh': refreshToken});
  }

  Future<void> checkLogin() async {
    try {
      await _dio.get<Object?>('auth/me/');
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  Future<AuthSession?> checkVerification(String waitToken) async {
    final response = await _post('auth/verification-status/', {
      'wait_token': waitToken,
    });
    final body = response.data;
    if (body is! Map || body['verified'] != true) return null;
    final session = AuthSession.fromAnswer(body);
    if (session == null) {
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return session;
  }

  Future<void> resendVerification(String email) async {
    await _post('auth/resend-verification/', {'email': cleanEmail(email)});
  }

  Future<Response<Object?>> _post(
    String path,
    Map<String, Object?> data,
  ) async {
    try {
      return await _dio.post<Object?>(path, data: data);
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }
}

String cleanEmail(String email) => email.trim().toLowerCase();

String? _waitToken(Object? body) {
  if (body is! Map) return null;
  final token = body['wait_token'];
  return token is String && token.isNotEmpty ? token : null;
}

String? _savedEmail(Object? body) {
  if (body is! Map) return null;
  final user = body['user'];
  if (user is! Map) return null;
  final email = user['email'];
  return email is String && email.isNotEmpty ? email : null;
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(dioProvider));
});
