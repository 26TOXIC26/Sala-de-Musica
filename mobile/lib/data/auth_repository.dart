import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_client.dart';
import '../core/api/api_exception.dart';
import 'auth_session.dart';
import 'linked_accounts.dart';
import 'pending_verification.dart';

/// The calls of the account: Register, the wait for the link of the email, Resend
/// the email, Log in, the check of the saved login, Forgot password, Reset
/// password, Change password, the Google sign-in and Log out. The others come in
/// the next mini phases.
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
  /// Gives back the email as the backend saved it (the next calls, like resend the
  /// email, must use this one) and the secret of this phone, to wait for the link
  /// of the email (`wait_token`, see [checkVerification]).
  ///
  /// Throws an [ApiException] when it fails: `invalid` (400) has the problems
  /// of the fields in `fieldErrors`, for example the email is already used.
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
    // The answer is `{message, user: {id, email, ...}, wait_token}`. If it ever
    // looks different, the email that we sent is the best we have, and without
    // the secret the page cannot go on by itself.
    return PendingVerification(
      email: _savedEmail(response.data) ?? sentEmail,
      waitToken: _waitToken(response.data),
    );
  }

  /// Logs in: `POST auth/login/`. The email is sent through [cleanEmail], the
  /// password as it was typed.
  ///
  /// Gives back the login (the two tokens).
  ///
  /// Throws an [ApiException] when it fails: `unauthorized` (401) says the email
  /// or the password is wrong, and `emailNotVerified` (403) says that the
  /// account exists and the password is right, but the email must be verified
  /// first.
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
      // The backend said "yes" but did not give the login. We cannot go on.
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return session;
  }

  /// Asks for an email with the code that resets the password:
  /// `POST auth/forgot-password/`. The email is sent through [cleanEmail].
  ///
  /// The backend always answers "yes", even for an email that it does not know
  /// (so nobody can find out who has an account). The page must not say more
  /// than the backend does: it always shows the same message.
  ///
  /// Throws an [ApiException] when it fails: `invalid` (400) says that the
  /// backend does not accept the text as an email address, and the other kinds
  /// say that the backend could not be reached.
  Future<void> forgotPassword(String email) async {
    await _post('auth/forgot-password/', {'email': cleanEmail(email)});
  }

  /// Sets a new password with the code of the email: `POST auth/reset-password/`.
  ///
  /// The spaces around the code are cut (a paste can bring them, and a code never
  /// has them). The password is sent as it was typed. The backend uses the code
  /// **once**: it is gone after a good reset.
  ///
  /// Throws an [ApiException] when it fails: `invalid` (400) says that the code
  /// is wrong or too old (`Invalid reset token.`, `Password reset token
  /// expired.`, in the message), or that a field is not accepted (`fieldErrors`
  /// has `token` or `new_password`, for example *Ensure this field has at least
  /// 8 characters.*).
  Future<void> resetPassword({
    required String code,
    required String newPassword,
  }) async {
    await _post('auth/reset-password/', {
      'token': code.trim(),
      'new_password': newPassword,
    });
  }

  /// Changes the password of the user who is logged in:
  /// `POST auth/change-password/ {old_password, new_password}`.
  ///
  /// Both passwords are sent as they were typed (the backend cuts the spaces at
  /// both ends). The call needs the access token (`AuthInterceptor` puts it).
  /// A good change **ends every login of the user** on the backend (gap G19): a
  /// stolen login or a lost phone stops there. The answer gives this phone a new
  /// login, which this returns (`null` when the backend gives none: an older
  /// backend, where the old login stays good). `ChangePassword` saves it.
  ///
  /// Throws an [ApiException] when it fails: `invalid` (400) says that the
  /// current password is wrong (`Incorrect current password.`, in the message),
  /// or that a field is not accepted (`fieldErrors` has `old_password` or
  /// `new_password`, for example *Ensure this field has at least 8 characters.*).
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

  /// Signs in with Google: `POST auth/social/ {provider, token}`.
  ///
  /// [provider] is `google` (the backend also knows `facebook`, but the app has
  /// no Facebook sign-in). [token] is what Google gave to the user (an ID token).
  /// While the backend runs with `DEBUG=True` it also accepts the text of the dev
  /// token (see `DevSocialTokenSource`).
  ///
  /// The backend makes the account if the email is new (already verified, since
  /// Google checked it), or signs in the user that has this email. It answers
  /// like Log in: `{tokens, user}`.
  ///
  /// Throws an [ApiException] when it fails: `invalid` (400) says that the token
  /// was not accepted, or that the provider gave no email.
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
      // The backend said "yes" but did not give the login. We cannot go on.
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return session;
  }

  /// Links a social account to the user who is logged in: the same `POST auth/social/ {provider, token}`
  /// as [socialLogin], but **with** the login (`AuthInterceptor` puts it on this call when the user is
  /// signed in), so the backend links the account instead of signing in. It answers `{message, user}`, and
  /// the user has the new list of the linked accounts.
  ///
  /// Throws an [ApiException] when it fails: `invalid` (400) says that the token was not accepted, or that
  /// this social account is linked to another account of Music Room (the sentence of the backend says
  /// *another profile*).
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
      // A login, not a link: the call went without the login of the user. Nothing was linked to them.
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return LinkedAccounts.fromUser(body['user']);
  }

  /// The social accounts that are linked to the user: `GET auth/me/` (`linked_providers` and
  /// `linked_accounts`).
  ///
  /// Throws an [ApiException] when it fails.
  Future<LinkedAccounts> fetchLinkedAccounts() async {
    try {
      final response = await _dio.get<Object?>('auth/me/');
      return LinkedAccounts.fromUser(response.data);
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  /// Cancels the login on the backend: `POST auth/logout/ {refresh}`. The backend
  /// blocks that refresh token, so nobody can make a new access token with it.
  ///
  /// The call needs the access token (`AuthInterceptor` puts it). Throws an
  /// [ApiException] when it fails: `invalid` (400) says that the refresh token is
  /// already dead (blocked, or too old), so there is nothing left to cancel.
  Future<void> logout({required String refreshToken}) async {
    await _post('auth/logout/', {'refresh': refreshToken});
  }

  /// Asks the backend if the saved login still works: `GET auth/me/`.
  ///
  /// The token goes on the call by itself (see `AuthInterceptor`), and an old
  /// access token is renewed on the way. So this call only fails when the login
  /// is really dead, or when the backend cannot be reached.
  ///
  /// Throws an [ApiException] when it fails: `unauthorized` (401) says the
  /// login is dead (the refresh did not help), the other kinds (`noNetwork`,
  /// `timeout`, `server`) say that we could not find out.
  Future<void> checkLogin() async {
    try {
      await _dio.get<Object?>('auth/me/');
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  /// Asks if the user opened the link of the email: `POST auth/verification-status/
  /// {wait_token}` (gap G27). [waitToken] is the secret that Register (or Log in)
  /// gave to this phone.
  ///
  /// Gives back `null` while the link is not opened. When it is, the email is
  /// verified **and the user is logged in**: the backend gives the login, once (the
  /// secret is used up).
  ///
  /// Throws an [ApiException] when it fails: `invalid` (400) says that the secret is
  /// unknown, already used or too old (more than 24 hours), so this phone cannot
  /// wait any more and the user logs in as usual. The other kinds (`noNetwork`,
  /// `timeout`, `server`, `tooManyRequests`) say that we could not find out: the
  /// page asks again.
  Future<AuthSession?> checkVerification(String waitToken) async {
    final response = await _post('auth/verification-status/', {
      'wait_token': waitToken,
    });
    final body = response.data;
    if (body is! Map || body['verified'] != true) return null;
    final session = AuthSession.fromAnswer(body);
    if (session == null) {
      // The backend said "verified" but did not give the login. We cannot go on.
      throw ApiException.fromResponse(statusCode: response.statusCode);
    }
    return session;
  }

  /// Asks for a new email with the link: `POST auth/resend-verification/`. The secret
  /// of this phone stays good: the page goes on when the new link is opened.
  ///
  /// The backend always answers "yes", even for an email that it does not
  /// know (so nobody can find out who has an account).
  Future<void> resendVerification(String email) async {
    await _post('auth/resend-verification/', {'email': cleanEmail(email)});
  }

  /// Sends [data] to [path] and gives back the answer. A failure becomes an
  /// [ApiException].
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

/// An email as the app always sends it: no space around it, all in lower case.
///
/// The backend keeps emails in lower case and finds an account whatever the
/// capitals (gap G18 in `plan.md`, fixed); before, it compared them letter by
/// letter, and `Maya@studio.cc` was a second account. Every call that sends an
/// email still uses this function, so the app sends the email that the backend
/// keeps.
String cleanEmail(String email) => email.trim().toLowerCase();

/// The secret to wait for the link inside the answer of Register, or `null` if it
/// is not there.
String? _waitToken(Object? body) {
  if (body is! Map) return null;
  final token = body['wait_token'];
  return token is String && token.isNotEmpty ? token : null;
}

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
