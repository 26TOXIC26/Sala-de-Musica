import 'package:app/data/auth_session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const session = AuthSession(
    accessToken: 'access-1',
    refreshToken: 'refresh-1',
  );

  test('two sessions with the same tokens are equal', () {
    const same = AuthSession(
      accessToken: 'access-1',
      refreshToken: 'refresh-1',
    );

    expect(session, same);
    expect(session.hashCode, same.hashCode);
  });

  test('a session with another token is not equal', () {
    const otherAccess = AuthSession(
      accessToken: 'access-2',
      refreshToken: 'refresh-1',
    );
    const otherRefresh = AuthSession(
      accessToken: 'access-1',
      refreshToken: 'refresh-2',
    );

    expect(session, isNot(otherAccess));
    expect(session, isNot(otherRefresh));
  });

  test('the tokens never appear when a session is written as text', () {
    // A session can end up in a log or in an error message by mistake.
    final text = '$session';

    expect(text, isNot(contains('access-1')));
    expect(text, isNot(contains('refresh-1')));
  });
}
