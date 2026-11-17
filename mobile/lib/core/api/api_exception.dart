import 'dart:convert';

import 'package:dio/dio.dart';

/// What kind of problem it is. A screen looks at this to decide what to do
/// (show a message at a field, go to the login page, show a Retry button...).
///
/// `plan.md` (part 3.5) says what the app does for each kind.
enum ApiErrorKind {
  /// 400 (or 422): what the user wrote is wrong. See [ApiException.fieldErrors].
  invalid,

  /// 401: wrong login, or no token, or the token is too old.
  unauthorized,

  /// 403: the server says "you are not allowed".
  forbidden,

  /// 403 with `needs_verification: true` (log in): the email and the password
  /// are right, but the email is not verified yet. The user must verify it
  /// first, so this is not the same as [forbidden].
  emailNotVerified,

  /// 404: it does not exist, or it is private and you cannot see it.
  notFound,

  /// 409: someone changed the same thing before us (the playlist order).
  conflict,

  /// 429: too many tries in a short time (log in, register, forgot password and
  /// resend the email). The user must wait a little.
  tooManyRequests,

  /// 5xx: the server has a problem.
  server,

  /// No answer at all: the server is off, the address is wrong, or there is
  /// no network.
  noNetwork,

  /// The server answered too slowly.
  timeout,

  /// Anything else (a cancelled request, a bad certificate, a 405...).
  unknown,
}

/// A problem with a call to the backend, in a form that a screen can use.
///
/// Dio throws a `DioException`, and the answer of the backend can have many
/// shapes. A screen should not know about that. It catches this one class:
///
/// ```dart
/// try {
///   await dio.post('auth/login/', data: {...});
/// } catch (error) {
///   final problem = ApiException.from(error);
///   // problem.message is a sentence for the user.
/// }
/// ```
///
/// The shapes that our backend really sends (checked on the real backend):
///
/// - `{"error": "Invalid email or password."}`: a sentence in `error`.
/// - `{"detail": "Not found."}`: a sentence in `detail` (Django REST does this
///   for 401, 403, 404, 405 and 429).
/// - `{"email": ["Enter a valid email address."], "password": [...]}`: a list
///   of problems for each field (a 400 when the input is wrong). A key
///   `non_field_errors` is a problem that belongs to no field.
/// - A list: `["You cannot send a friend request to yourself."]`.
/// - A web page (HTML), for example for an unknown address or a crash.
/// - Nothing at all: no answer, or too slow.
class ApiException implements Exception {
  const ApiException({
    required this.kind,
    required this.message,
    this.statusCode,
    this.fieldErrors = const {},
    this.waitToken,
    this.premiumRequired = false,
  });

  /// Turns anything that was thrown into an [ApiException]. Use this in a
  /// `catch`: it accepts a `DioException`, an [ApiException] (it comes back
  /// unchanged) and any other error.
  factory ApiException.from(Object error) {
    if (error is ApiException) return error;
    if (error is DioException) return ApiException.fromDioException(error);
    return const ApiException(
      kind: ApiErrorKind.unknown,
      message: _defaultUnknown,
    );
  }

  /// Turns a Dio error into an [ApiException].
  factory ApiException.fromDioException(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ApiException(
          kind: ApiErrorKind.timeout,
          message: _defaultTimeout,
        );
      case DioExceptionType.connectionError:
        return const ApiException(
          kind: ApiErrorKind.noNetwork,
          message: _defaultNoNetwork,
        );
      case DioExceptionType.badCertificate:
        return const ApiException(
          kind: ApiErrorKind.unknown,
          message: 'The security certificate of the server is not trusted.',
        );
      case DioExceptionType.cancel:
        return const ApiException(
          kind: ApiErrorKind.unknown,
          message: 'The request was cancelled.',
        );
      case DioExceptionType.badResponse:
      case DioExceptionType.unknown:
        // The server answered (even if Dio could not read the answer), so the
        // status code still tells us what happened.
        final response = error.response;
        if (response == null) {
          return const ApiException(
            kind: ApiErrorKind.unknown,
            message: _defaultUnknown,
          );
        }
        return ApiException.fromResponse(
          statusCode: response.statusCode,
          body: response.data,
        );
    }
  }

  /// Makes an [ApiException] from what the server answered: the status code
  /// and the body (Dio gives the body already decoded: a `Map`, a `List` or a
  /// `String`).
  factory ApiException.fromResponse({int? statusCode, Object? body}) {
    final data = _decode(body);
    // The backend says `needs_verification: true` when a user logs in with an
    // email that is not verified. It is a 403, but it needs its own handling.
    final needsVerification =
        statusCode == 403 && data is Map && data['needs_verification'] == true;
    // The backend says `code: premium_required` when a Free user makes a call that only Premium
    // may make (bonus VI.3). It is a 403 with a sentence; the code tells the app to offer the switch.
    final premiumRequired =
        statusCode == 403 && data is Map && data['code'] == 'premium_required';
    final kind = needsVerification
        ? ApiErrorKind.emailNotVerified
        : _kindOf(statusCode);

    // The sentence that the server wrote for the user, if there is one.
    String? text;
    var fieldErrors = <String, String>{};
    String? waitToken;

    if (data is Map) {
      text = _firstText(data['error']);
      // After the right password the backend also gives the secret that lets this
      // phone wait for the link of the email (gap G27).
      if (needsVerification) waitToken = _firstText(data['wait_token']);
      // `detail` is the technical text of Django ("Authentication credentials
      // were not provided."), so for a 401 we say our own sentence instead.
      // (`error` is different: for a wrong login it is a good sentence.)
      if (kind != ApiErrorKind.unauthorized) {
        text ??= _firstText(data['detail']);
      }
      if (text == null && kind == ApiErrorKind.invalid) {
        fieldErrors = _fieldErrors(data);
        text = fieldErrors.values.firstOrNull;
      }
    } else if (data is List) {
      text = _firstText(data);
    }

    // For these four the app has its own sentence (the first three also have
    // their own page). The text of the server is a technical one ("No Playlist
    // matches the given query.", "...check your inbox (Mailhog)", "Request was
    // throttled. Expected available in 60 seconds.").
    if (kind == ApiErrorKind.notFound ||
        kind == ApiErrorKind.server ||
        kind == ApiErrorKind.emailNotVerified ||
        kind == ApiErrorKind.tooManyRequests) {
      text = null;
    }

    return ApiException(
      kind: kind,
      statusCode: statusCode,
      message: text ?? _defaultMessage(kind),
      fieldErrors: fieldErrors,
      waitToken: waitToken,
      premiumRequired: premiumRequired,
    );
  }

  /// What kind of problem it is.
  final ApiErrorKind kind;

  /// A sentence for the user. It is never empty.
  final String message;

  /// The status code of the answer (400, 401...). `null` when the server did
  /// not answer.
  final int? statusCode;

  /// The problems of a form, by field: `{'email': 'Enter a valid email
  /// address.'}`. Only the first problem of each field is kept. The key
  /// `non_field_errors` is a problem that belongs to no field. It is empty when
  /// the server did not talk about fields.
  final Map<String, String> fieldErrors;

  /// The secret to wait for the link of the email: only in an
  /// [ApiErrorKind.emailNotVerified] answer, and only when the backend gave it. It
  /// is not in [toString] (a secret must not be written in a log).
  final String? waitToken;

  /// `true` for a 403 that says `code: premium_required`: the call is only for Premium users
  /// (bonus VI.3). [message] is the sentence of the backend (*Only Premium members can ...*);
  /// the app offers the switch to Premium next to it.
  final bool premiumRequired;

  @override
  String toString() {
    final status = statusCode == null ? '' : ', $statusCode';
    return 'ApiException(${kind.name}$status): $message';
  }
}

// --- The default sentences ---------------------------------------------------

const _defaultNoNetwork =
    "Can't reach the server. Check your connection and the server address.";
const _defaultTimeout = 'The server is too slow to answer. Try again.';
const _defaultUnknown = 'Something went wrong. Try again.';

String _defaultMessage(ApiErrorKind kind) {
  switch (kind) {
    case ApiErrorKind.invalid:
      return 'Please check what you wrote and try again.';
    case ApiErrorKind.unauthorized:
      return 'Please log in again.';
    case ApiErrorKind.forbidden:
      return 'You are not allowed to do this.';
    case ApiErrorKind.emailNotVerified:
      return 'Your email is not verified yet. Check your inbox.';
    case ApiErrorKind.notFound:
      return 'Not found.';
    case ApiErrorKind.conflict:
      return 'This changed on the server. Reload it and try again.';
    case ApiErrorKind.tooManyRequests:
      return 'Too many tries. Wait a minute.';
    case ApiErrorKind.server:
      return 'The server has a problem. Try again in a moment.';
    case ApiErrorKind.noNetwork:
      return _defaultNoNetwork;
    case ApiErrorKind.timeout:
      return _defaultTimeout;
    case ApiErrorKind.unknown:
      return _defaultUnknown;
  }
}

// --- Reading the answer --------------------------------------------------------

ApiErrorKind _kindOf(int? statusCode) {
  if (statusCode == null) return ApiErrorKind.unknown;
  if (statusCode >= 500) return ApiErrorKind.server;
  switch (statusCode) {
    case 400:
    case 422:
      return ApiErrorKind.invalid;
    case 401:
      return ApiErrorKind.unauthorized;
    case 403:
      return ApiErrorKind.forbidden;
    case 404:
      return ApiErrorKind.notFound;
    case 409:
      return ApiErrorKind.conflict;
    case 429:
      return ApiErrorKind.tooManyRequests;
    default:
      return ApiErrorKind.unknown;
  }
}

/// The body as a `Map` or a `List`, or `null` when it is something else (a web
/// page, an empty body...). A `String` that looks like JSON is decoded: that
/// happens when a call asked for plain text.
Object? _decode(Object? body) {
  if (body is Map || body is List) return body;
  if (body is String) {
    final text = body.trim();
    if (text.startsWith('{') || text.startsWith('[')) {
      try {
        return jsonDecode(text);
      } on FormatException {
        return null;
      }
    }
  }
  return null;
}

/// The first sentence inside [value]. It can be a `String`, a `List` of
/// sentences, or a `Map` that holds them. Numbers and `true` / `false` (like
/// `"conflict": true` in a 409) are not sentences.
String? _firstText(Object? value) {
  if (value is String) {
    final text = value.trim();
    return text.isEmpty ? null : text;
  }
  if (value is List) {
    for (final item in value) {
      final text = _firstText(item);
      if (text != null) return text;
    }
  }
  if (value is Map) {
    for (final item in value.values) {
      final text = _firstText(item);
      if (text != null) return text;
    }
  }
  return null;
}

/// `{'email': ['Bad.', 'Worse.'], 'age': []}` gives `{'email': 'Bad.'}`.
Map<String, String> _fieldErrors(Map data) {
  final result = <String, String>{};
  for (final entry in data.entries) {
    final text = _firstText(entry.value);
    if (text != null) result[entry.key.toString()] = text;
  }
  return result;
}
