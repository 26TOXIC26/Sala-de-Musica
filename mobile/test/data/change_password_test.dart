import 'package:app/core/api/api_client.dart';
import 'package:app/core/api/api_exception.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:app/data/auth_controller.dart';
import 'package:app/data/auth_session.dart';
import 'package:app/data/change_password.dart';
import 'package:app/data/token_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_http_adapter.dart';
import '../helpers/memory_token_store.dart';
import '../helpers/pump_app.dart';

// What the sheet *Change password* does: the change on the backend, then the new
// login of the answer (gap G19: a good change ends every login of the user).

const _oldLogin = AuthSession(
  accessToken: 'access-1',
  refreshToken: 'refresh-1',
);
const _newLogin = AuthSession(
  accessToken: 'access-2',
  refreshToken: 'refresh-2',
);

Future<({ProviderContainer container, MemoryTokenStore store})> _start(
  HttpClientAdapter adapter,
) async {
  final store = MemoryTokenStore(_oldLogin);
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(await fakePreferences()),
      clientInfoProvider.overrideWithValue(fakeClientInfo),
      httpClientAdapterProvider.overrideWithValue(adapter),
      tokenStoreProvider.overrideWithValue(store),
    ],
  );
  addTearDown(container.dispose);
  await container.read(authControllerProvider.future);
  return (container: container, store: store);
}

Future<void> _change(ProviderContainer container) {
  return container
      .read(changePasswordProvider)
      .run(currentPassword: 'OldSecret123', newPassword: 'NewSecret456');
}

void main() {
  test('a good change saves the new login of the answer', () async {
    final app = await _start(
      FakeHttpAdapter.answers(
        200,
        '{"message": "Password has been successfully updated.", '
        '"tokens": {"access": "access-2", "refresh": "refresh-2"}}',
      ),
    );

    await _change(app.container);

    expect(app.store.session, _newLogin);
    expect(app.container.read(authControllerProvider).value, _newLogin);
  });

  test('a refused change saves nothing', () async {
    final app = await _start(
      FakeHttpAdapter.answers(400, '{"error": "Incorrect current password."}'),
    );

    await expectLater(_change(app.container), throwsA(isA<ApiException>()));

    expect(app.store.session, _oldLogin);
    expect(app.container.read(authControllerProvider).value, _oldLogin);
  });

  test('an answer without a login keeps the old one', () async {
    final app = await _start(
      FakeHttpAdapter.answers(
        200,
        '{"message": "Password has been successfully updated."}',
      ),
    );

    await _change(app.container);

    expect(app.store.session, _oldLogin);
    expect(app.container.read(authControllerProvider).value, _oldLogin);
  });
}
