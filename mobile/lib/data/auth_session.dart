class AuthSession {
  const AuthSession({required this.accessToken, required this.refreshToken});

  final String accessToken;
  final String refreshToken;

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

  @override
  String toString() => 'AuthSession(tokens hidden)';
}
