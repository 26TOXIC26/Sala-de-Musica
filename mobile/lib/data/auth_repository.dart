import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_client.dart';
import '../core/api/api_exception.dart';

/// The calls of the account: for now only Register. Verify, Log in and the
/// others come in the next mini phases.
///
/// A page does not talk to Dio itself, it asks this class. When a call fails,
/// the class throws an [ApiException] (so the page does not have to know the
/// shapes of the errors of Dio and of the backend).
class AuthRepository {
  AuthRepository(this._dio);

  final Dio _dio;

  /// Makes a new account: `POST auth/register/`. The backend then sends an email
  /// with the code that verifies the address.
  ///
  /// The spaces around the name and the email are cut, and the email is sent in
  /// lower case (see [cleanEmail]). The password is sent as it was typed.
  ///
  /// Gives back the email as the backend saved it. The next calls (resend the
  /// email, verify...) must use this one.
  ///
  /// Throws an [ApiException] when it fails: `invalid` (400) has the problems
  /// of the fields in `fieldErrors`, for example the email is already used.
  Future<String> register({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final sentEmail = cleanEmail(email);

    final Response<Object?> response;
    try {
      response = await _dio.post<Object?>(
        'auth/register/',
        data: {
          'email': sentEmail,
          'password': password,
          'display_name': displayName.trim(),
        },
      );
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
    // The answer is `{message, user: {id, email, ...}}`. If it ever looks
    // different, the email that we sent is the best we have.
    return _savedEmail(response.data) ?? sentEmail;
  }
}

/// An email as the app always sends it: no space around it, all in lower case.
///
/// The backend compares emails letter by letter. So `Maya@studio.cc` and
/// `maya@studio.cc` would be two accounts, and `alice@42.FR` (the domain of an
/// existing `alice@42.fr`) even crashes it with a 500 (gap G18 in `plan.md`).
/// Every call that sends an email uses this function, so the app never makes
/// that mistake.
String cleanEmail(String email) => email.trim().toLowerCase();

/// The email inside the answer of Register, or `null` if it is not there.
String? _savedEmail(Object? body) {
  if (body is! Map) return null;
  final user = body['user'];
  if (user is! Map) return null;
  final email = user['email'];
  return email is String && email.isNotEmpty ? email : null;
}

/// The account calls, ready for a page to use (`ref.read(authRepositoryProvider)`).
///
/// It uses the Dio client of the app, so it talks to the saved server address.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(dioProvider));
});
