/// The login of the user: the two tokens that the backend gives when the user
/// is verified or logs in.
///
/// - The **access** token goes in the `Authorization` header of every call. It
///   lives 60 minutes.
/// - The **refresh** token gets a new access token when the old one is too old.
///   It lives 7 days, and it changes each time it is used (plan.md 3.1).
class AuthSession {
  const AuthSession({required this.accessToken, required this.refreshToken});

  final String accessToken;
  final String refreshToken;

  /// Reads the login in the answer of the backend. Verify email (and later Log
  /// in) answer `{"tokens": {"access": "...", "refresh": "..."}, "user": {...}}`.
  ///
  /// Gives `null` when the answer does not look like that.
  static AuthSession? fromAnswer(Object? body) {
    if (body is! Map) return null;
    final tokens = body['tokens'];
    if (tokens is! Map) return null;
    final access = tokens['access'];
    final refresh = tokens['refresh'];
    if (access is! String || access.isEmpty) return null;
    if (refresh is! String || refresh.isEmpty) return null;
    return AuthSession(accessToken: access, refreshToken: refresh);
  }

  @override
  bool operator ==(Object other) {
    return other is AuthSession &&
        other.accessToken == accessToken &&
        other.refreshToken == refreshToken;
  }

  @override
  int get hashCode => Object.hash(accessToken, refreshToken);

  /// A token is a secret. If somebody writes a session in a log (or in an error
  /// message), the tokens must not be in it.
  @override
  String toString() => 'AuthSession(tokens hidden)';
}
