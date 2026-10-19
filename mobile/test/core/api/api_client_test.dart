import 'package:app/core/api/api_client.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_http_adapter.dart';
import '../../helpers/pump_app.dart';

/// The 3 headers that every request must carry.
const _headers = {
  'X-Client-Platform': 'Android',
  'X-Device-Model': 'Pixel 8',
  'X-App-Version': '0.1.0',
};

void main() {
  group('apiBaseUrl', () {
    test('adds /api/ after the server address', () {
      expect(apiBaseUrl('http://localhost:8000'), 'http://localhost:8000/api/');
      expect(apiBaseUrl('http://10.0.2.2:8000'), 'http://10.0.2.2:8000/api/');
    });

    test('does not write // when the address ends with a /', () {
      expect(
        apiBaseUrl('http://localhost:8000/'),
        'http://localhost:8000/api/',
      );
    });
  });

  group('createDio', () {
    test('a call goes to the server address, under /api/', () async {
      final adapter = FakeHttpAdapter.answers(200);
      final dio = createDio(
        serverAddress: 'http://192.168.1.20:8000',
        clientInfo: fakeClientInfo,
        adapter: adapter,
      );

      await dio.get<void>('auth/me/');

      expect(
        adapter.requests.single.uri.toString(),
        'http://192.168.1.20:8000/api/auth/me/',
      );
    });

    test(
      'every request carries the 3 headers: GET, POST and the others',
      () async {
        final adapter = FakeHttpAdapter.answers(200);
        final dio = createDio(
          serverAddress: 'http://localhost:8000',
          clientInfo: fakeClientInfo,
          adapter: adapter,
        );

        await dio.get<void>('auth/me/');
        await dio.post<void>('auth/login/', data: {'email': 'alice@42.fr'});
        await dio.patch<void>('playlists/1/', data: {'title': 'New'});
        await dio.delete<void>('playlists/1/');

        expect(adapter.requests.length, 4);
        for (final request in adapter.requests) {
          for (final header in _headers.entries) {
            expect(
              request.headers[header.key],
              header.value,
              reason: '${request.method} ${request.path}: ${header.key}',
            );
          }
        }
      },
    );

    test('a request that adds its own headers keeps the 3 headers', () async {
      final adapter = FakeHttpAdapter.answers(200);
      final dio = createDio(
        serverAddress: 'http://localhost:8000',
        clientInfo: fakeClientInfo,
        adapter: adapter,
      );

      await dio.get<void>(
        'auth/me/',
        options: Options(headers: {'Authorization': 'Bearer abc'}),
      );

      final sent = adapter.requests.single.headers;
      expect(sent['Authorization'], 'Bearer abc');
      expect(sent['X-Client-Platform'], 'Android');
      expect(sent['X-Device-Model'], 'Pixel 8');
      expect(sent['X-App-Version'], '0.1.0');
    });

    test('waits 5 seconds to reach the server, and 10 for its answer', () {
      final dio = createDio(
        serverAddress: 'http://localhost:8000',
        clientInfo: fakeClientInfo,
      );

      expect(dio.options.connectTimeout, const Duration(seconds: 5));
      expect(dio.options.receiveTimeout, const Duration(seconds: 10));
    });
  });

  group('the providers', () {
    /// A box of providers like the one of the app.
    Future<ProviderContainer> container({
      Map<String, Object> saved = const {},
      HttpClientAdapter? adapter,
    }) async {
      final preferences = await fakePreferences(saved);
      final box = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          clientInfoProvider.overrideWithValue(fakeClientInfo),
          httpClientAdapterProvider.overrideWithValue(adapter),
        ],
      );
      addTearDown(box.dispose);
      return box;
    }

    test('dioProvider talks to the saved address', () async {
      final box = await container(
        saved: {serverAddressKey: 'http://192.168.1.20:8000'},
      );

      expect(
        box.read(dioProvider).options.baseUrl,
        'http://192.168.1.20:8000/api/',
      );
    });

    test(
      'dioProvider talks to the default address when nothing is saved',
      () async {
        final box = await container();

        expect(
          box.read(dioProvider).options.baseUrl,
          '${box.read(serverAddressProvider)}/api/',
        );
      },
    );

    test('a new saved address gives a new client', () async {
      final box = await container();
      final before = box.read(dioProvider);

      await box
          .read(serverAddressProvider.notifier)
          .save('http://192.168.1.20:8000');
      final after = box.read(dioProvider);

      expect(after, isNot(same(before)));
      expect(after.options.baseUrl, 'http://192.168.1.20:8000/api/');
    });

    test(
      'dioFactoryProvider makes a client for any address, with the 3 headers',
      () async {
        final adapter = FakeHttpAdapter.answers(200);
        final box = await container(adapter: adapter);

        final dio = box.read(dioFactoryProvider)('http://10.0.2.2:8000');
        await dio.get<void>('auth/me/');

        final request = adapter.requests.single;
        expect(request.uri.toString(), 'http://10.0.2.2:8000/api/auth/me/');
        expect(request.headers['X-Client-Platform'], 'Android');
      },
    );
  });
}
