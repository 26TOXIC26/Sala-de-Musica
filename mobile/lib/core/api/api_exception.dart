import 'dart:convert';

import 'package:dio/dio.dart';

enum ApiErrorKind {
  invalid,

  unauthorized,

  forbidden,

  emailNotVerified,

  notFound,

  conflict,

  tooManyRequests,

  server,

  noNetwork,

  timeout,

  unknown,
}

class ApiException implements Exception {
  const ApiException({
    required this.kind,
    required this.message,
    this.statusCode,
    this.fieldErrors = const {},
    this.waitToken,
    this.premiumRequired = false,
  });

  factory ApiException.from(Object error) {
    if (error is ApiException) return error;
    if (error is DioException) return ApiException.fromDioException(error);
    return const ApiException(
      kind: ApiErrorKind.unknown,
      message: _defaultUnknown,
    );
  }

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

  factory ApiException.fromResponse({int? statusCode, Object? body}) {
    final data = _decode(body);
    final needsVerification =
        statusCode == 403 && data is Map && data['needs_verification'] == true;
    final premiumRequired =
        statusCode == 403 && data is Map && data['code'] == 'premium_required';
    final kind = needsVerification
        ? ApiErrorKind.emailNotVerified
        : _kindOf(statusCode);

    String? text;
    var fieldErrors = <String, String>{};
    String? waitToken;

    if (data is Map) {
      text = _firstText(data['error']);
      if (needsVerification) waitToken = _firstText(data['wait_token']);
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

  final ApiErrorKind kind;

  final String message;

  final int? statusCode;

  final Map<String, String> fieldErrors;

  final String? waitToken;

  final bool premiumRequired;

  @override
  String toString() {
    final status = statusCode == null ? '' : ', $statusCode';
    return 'ApiException(${kind.name}$status): $message';
  }
}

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

Map<String, String> _fieldErrors(Map data) {
  final result = <String, String>{};
  for (final entry in data.entries) {
    final text = _firstText(entry.value);
    if (text != null) result[entry.key.toString()] = text;
  }
  return result;
}
