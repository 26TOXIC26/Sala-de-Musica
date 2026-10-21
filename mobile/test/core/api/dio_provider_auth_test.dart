import 'package:app/core/api/api_client.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:app/data/auth_controller.dart';
import 'package:app/data/auth_session.dart';
import 'package:app/data/token_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/memory_token_store.dart';
import '../../helpers/pump_app.dart';

// The client of the app (`dioProvider`) with the real `AuthController` (mini
// phase 1.13): the token comes from the saved login, a refresh saves the new
// tokens where the app saves its login, and a refused refresh signs out.

const _first = AuthSession(accessToken: 'access-1', refreshToken: 'refresh-1');

Future<ProviderContainer> _container(
  FakeAuthBackend backend,
  MemoryTokenStore store,
) async {
  final preferences = await fakePreferences();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(preferences),
      clientInfoProvider.overrideWithValue(fakeClientInfo),
      httpClientAdapterProvider.overrideWithValue(backend.adapter),
      tokenStoreProvider.overrideWithValue(store),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('a call carries the token of the saved login', () async {
    final backend = FakeAuthBackend();
    final container = await _container(backend, MemoryTokenStore(_first));

    await container.read(dioProvider).get<void>('users/me/');

    expect(backend.log, ['GET users/me/ Bearer access-1']);
  });

  test('a user who is signed out sends no token', () async {
    final backend = FakeAuthBackend();
    final container = await _container(backend, MemoryTokenStore());

    await container
        .read(dioProvider)
        .get<void>('users/me/')
        .catchError((_) => Response<void>(requestOptions: RequestOptions()));

    expect(backend.log, ['GET users/me/ -']);
  });

  test('a refresh saves the new tokens in the controller and in the store', () async {
    final backend = FakeAuthBackend()..validAccess = 'access-0';
    final store = MemoryTokenStore(_first);
    final container = await _container(backend, store);

    final response = await container.read(dioProvider).get<void>('users/me/');

    expect(response.statusCode, 200);
    const renewed = AuthSession(
      accessToken: 'access-2',
      refreshToken: 'refresh-2',
    );
    // The controller says it, and the phone has it saved (a restart keeps it).
    expect(container.read(authControllerProvider).value, renewed);
    expect(store.session, renewed);
  });

  test(
    '5 calls that fail together make 1 refresh, with the real controller',
    () async {
      final backend = FakeAuthBackend()..validAccess = 'access-0';
      final container = await _container(backend, MemoryTokenStore(_first));
      final dio = container.read(dioProvider);

      final answers = await Future.wait([
        for (var i = 0; i < 5; i++) dio.get<void>('users/$i/'),
      ]);

      expect(answers.map((r) => r.statusCode), everyElement(200));
      expect(backend.refreshCalls, 1);
    },
  );

  test('a refresh that is refused signs the user out everywhere', () async {
    final backend = FakeAuthBackend()
      ..validAccess = 'access-0'
      ..validRefresh = 'refresh-0';
    final store = MemoryTokenStore(_first);
    final container = await _container(backend, store);

    await container
        .read(dioProvider)
        .get<void>('users/me/')
        .catchError((_) => Response<void>(requestOptions: RequestOptions()));

    expect(container.read(authControllerProvider).value, isNull);
    expect(store.session, isNull);
  });

  test('the calls of Register, Log in... never carry the token', () async {
    final backend = FakeAuthBackend();
    final container = await _container(backend, MemoryTokenStore(_first));

    await container
        .read(dioProvider)
        .post<void>('auth/login/', data: {})
        .catchError((_) => Response<void>(requestOptions: RequestOptions()));

    expect(backend.log.single, 'POST auth/login/ -');
  });
}
