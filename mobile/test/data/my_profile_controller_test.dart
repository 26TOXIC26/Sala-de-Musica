import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:app/core/api/api_client.dart';
import 'package:app/core/api/api_exception.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:app/core/photos/photo_picker.dart';
import 'package:app/data/auth_controller.dart';
import 'package:app/data/auth_session.dart';
import 'package:app/data/my_profile.dart';
import 'package:app/data/my_profile_controller.dart';
import 'package:app/data/token_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_backend.dart';
import '../helpers/memory_token_store.dart';
import '../helpers/pump_app.dart';

// The profile of the user who is logged in (mini phase 2.8): it loads when the
// first page asks for it, it stays in memory, *Try again* loads it again, and a
// new login starts again from nothing.

const _alice = AuthSession(accessToken: 'access-1', refreshToken: 'refresh-1');
const _bob = AuthSession(accessToken: 'access-9', refreshToken: 'refresh-9');

/// The app with a user who is signed in: a container and the fake backend.
class _App {
  _App(this.container, this.backend);

  final ProviderContainer container;
  final FakeAuthBackend backend;

  AsyncValue<MyProfile> get profile => container.read(myProfileProvider);

  /// Waits until the profile is not loading any more.
  Future<void> loaded() async {
    final giveUp = DateTime.now().add(const Duration(seconds: 3));
    while (profile.isLoading && DateTime.now().isBefore(giveUp)) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    await pumpEventQueue();
  }
}

Future<_App> _start({
  AuthSession? saved = _alice,
  FakeAuthBackend? backend,
}) async {
  final fake = backend ?? FakeAuthBackend();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(await fakePreferences()),
      clientInfoProvider.overrideWithValue(fakeClientInfo),
      httpClientAdapterProvider.overrideWithValue(fake.adapter),
      tokenStoreProvider.overrideWithValue(MemoryTokenStore(saved)),
    ],
  );
  addTearDown(container.dispose);
  // The login is read before the app starts, like in `main()`.
  await container.read(authControllerProvider.future);
  return _App(container, fake);
}

void main() {
  group('loading', () {
    test('the first read starts the call, and the profile comes', () async {
      final app = await _start();

      expect(app.backend.profileCalls, 0, reason: 'nothing asked yet');
      expect(app.profile.isLoading, isTrue);
      await app.loaded();

      expect(app.backend.profileCalls, 1);
      expect(app.profile.value?.displayName, 'Maya Lin');
      expect(app.profile.value?.email, 'maya@studio.cc');
    });

    test('the call carries the token of the login', () async {
      final app = await _start();

      await app.loaded();

      expect(app.backend.log, contains('GET users/me/ Bearer access-1'));
    });

    test('the profile stays in memory: reading it again does not call the '
        'backend again', () async {
      final app = await _start();
      await app.loaded();

      app.container.read(myProfileProvider);
      app.container.read(myProfileProvider);
      await pumpEventQueue();

      expect(app.backend.profileCalls, 1);
    });
  });

  group('a problem', () {
    test(
      'the server is down: an ApiException (no network) is the state',
      () async {
        final backend = FakeAuthBackend()
          ..profileAnswer = (options) async {
            throw DioException.connectionError(
              requestOptions: options,
              reason: 'The server is off (a fake, for the test).',
            );
          };
        final app = await _start(backend: backend);

        app.container.read(myProfileProvider);
        await app.loaded();

        expect(app.profile.hasError, isTrue);
        expect(
          app.profile.error,
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.noNetwork,
          ),
        );
      },
    );

    test(
      'a login that is dead (401 and no renewal): the 401 is the state',
      () async {
        // The backend does not know these tokens, and refuses the renewal too.
        final app = await _start();
        app.backend
          ..validAccess = 'other-access'
          ..validRefresh = 'other-refresh';

        app.container.read(myProfileProvider);
        await app.loaded();

        expect(
          app.profile.error,
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.unauthorized,
          ),
        );
      },
    );
  });

  group('reload (Try again)', () {
    test(
      'after a problem, the same call is made again and the profile comes',
      () async {
        var serverIsBack = false;
        final backend = FakeAuthBackend()
          ..profileAnswer = (options) async {
            if (!serverIsBack) {
              throw DioException.connectionError(
                requestOptions: options,
                reason: 'The server is off (a fake, for the test).',
              );
            }
            return jsonAnswer(
              '{"id": "u1", "email": "a@b.cc", "display_name": "Back"}',
              200,
            );
          };
        final app = await _start(backend: backend);
        app.container.read(myProfileProvider);
        await app.loaded();
        expect(app.profile.hasError, isTrue);

        serverIsBack = true;
        final reloading = app.container
            .read(myProfileProvider.notifier)
            .reload();
        // While it works the state is `loading` (the page shows the spinner).
        expect(app.profile.isLoading, isTrue);
        await reloading;

        expect(app.profile.value?.displayName, 'Back');
        expect(app.backend.profileCalls, 2);
      },
    );

    test('a second problem is a problem again', () async {
      final backend = FakeAuthBackend()
        ..profileAnswer = (options) async =>
            jsonAnswer('<html>Server Error</html>', 500);
      final app = await _start(backend: backend);
      app.container.read(myProfileProvider);
      await app.loaded();

      await app.container.read(myProfileProvider.notifier).reload();

      expect(app.profile.hasError, isTrue);
      expect(app.backend.profileCalls, 2);
    });

    test(
      'a user who logs out while it works does not break anything',
      () async {
        final answer = Completer<void>();
        final backend = FakeAuthBackend()
          ..profileAnswer = (options) async {
            await answer.future;
            return jsonAnswer('{"id": "u1", "email": "a@b.cc"}', 200);
          };
        final app = await _start(backend: backend);
        app.container.listen(myProfileProvider, (_, _) {});
        final reloading = app.container
            .read(myProfileProvider.notifier)
            .reload();

        await app.container.read(authControllerProvider.notifier).signOut();
        await pumpEventQueue();
        answer.complete();
        await reloading;
        await pumpEventQueue();

        // The test fails by itself if an error came out of nowhere.
        expect(app.profile.isLoading, isFalse);
      },
    );
  });

  group('save', () {
    /// A profile that is loaded, with the page listening to it.
    Future<_App> loadedApp({FakeAuthBackend? backend}) async {
      final app = await _start(backend: backend);
      app.container.listen(myProfileProvider, (_, _) {});
      await app.loaded();
      expect(app.profile.hasValue, isTrue);
      return app;
    }

    test('sends the changes and keeps the profile that the backend answers '
        '(no second GET)', () async {
      final app = await loadedApp();
      expect(app.backend.profileCalls, 1);

      await app.container.read(myProfileProvider.notifier).save({
        'public_bio': 'A new bio',
        'music_preferences': ['Jazz'],
      });

      expect(app.profile.value?.publicBio, 'A new bio');
      expect(app.profile.value?.musicPreferences, ['Jazz']);
      // Nothing else changed.
      expect(app.profile.value?.displayName, 'Maya Lin');
      expect(app.profile.value?.email, 'maya@studio.cc');
      expect(app.backend.patchBodies, [
        {
          'public_bio': 'A new bio',
          'music_preferences': ['Jazz'],
        },
      ]);
      expect(app.backend.log.last, 'PATCH users/me/ Bearer access-1');
      expect(app.backend.profileCalls, 1);
    });

    test('the profile is the one of the backend, not the one that was sent '
        '(the backend cuts the spaces of a name)', () async {
      final app = await loadedApp();

      await app.container.read(myProfileProvider.notifier).save({
        'display_name': '  Maya L.  ',
      });

      expect(app.profile.value?.displayName, 'Maya L.');
    });

    test('while it saves the profile stays there (the page does not show a '
        'spinner)', () async {
      final answer = Completer<void>();
      final backend = FakeAuthBackend();
      final app = await loadedApp(backend: backend);
      backend.patchAnswer = (options) async {
        await answer.future;
        return jsonAnswer('{"id": "u1", "email": "a@b.cc"}', 200);
      };

      final saving = app.container.read(myProfileProvider.notifier).save({
        'public_bio': 'x',
      });
      await pumpEventQueue();

      expect(app.profile.isLoading, isFalse);
      expect(app.profile.value?.displayName, 'Maya Lin');

      answer.complete();
      await saving;
      expect(app.profile.value?.email, 'a@b.cc');
    });

    test('a refusal of the backend is thrown, and the profile does not '
        'change', () async {
      final app = await loadedApp();
      final before = app.profile.value;

      await expectLater(
        app.container.read(myProfileProvider.notifier).save({
          'display_name': '',
        }),
        throwsA(
          isA<ApiException>()
              .having((e) => e.kind, 'kind', ApiErrorKind.invalid)
              .having((e) => e.fieldErrors, 'fieldErrors', {
                'display_name': 'This field may not be blank.',
              }),
        ),
      );

      expect(app.profile.value, before);
      expect(app.profile.hasError, isFalse);
    });

    test(
      'a server that is off is thrown, and the profile does not change',
      () async {
        final app = await loadedApp();
        final before = app.profile.value;
        app.backend.patchAnswer = (options) async {
          throw DioException.connectionError(
            requestOptions: options,
            reason: 'The server is off (a fake, for the test).',
          );
        };

        await expectLater(
          app.container.read(myProfileProvider.notifier).save({
            'public_bio': 'x',
          }),
          throwsA(
            isA<ApiException>().having(
              (e) => e.kind,
              'kind',
              ApiErrorKind.noNetwork,
            ),
          ),
        );

        expect(app.profile.value, before);
        expect(app.profile.hasError, isFalse);
      },
    );

    test('a user who logs out while it saves does not break anything, and the '
        'old answer is lost', () async {
      final answer = Completer<void>();
      final backend = FakeAuthBackend();
      final app = await loadedApp(backend: backend);
      backend.patchAnswer = (options) async {
        await answer.future;
        return jsonAnswer(
          '{"id": "u1", "email": "maya@studio.cc", '
          '"display_name": "Late answer"}',
          200,
        );
      };

      final saving = app.container.read(myProfileProvider.notifier).save({
        'display_name': 'Late answer',
      });
      await pumpEventQueue();
      await app.container.read(authControllerProvider.notifier).signOut();
      await pumpEventQueue();
      answer.complete();
      await saving;
      await pumpEventQueue();

      // The test fails by itself if an error came out of nowhere. The profile of
      // the user who left is not shown to anybody.
      expect(app.profile.value?.displayName, isNot('Late answer'));
    });
  });

  group('the photo (mini phase 8.2)', () {
    PickedPhoto photo(String name) =>
        PickedPhoto(bytes: Uint8List.fromList([1, 2, 3]), fileName: name);

    Future<_App> loadedApp({FakeAuthBackend? backend}) async {
      final app = await _start(backend: backend);
      app.container.listen(myProfileProvider, (_, _) {});
      await app.loaded();
      expect(app.profile.hasValue, isTrue);
      return app;
    }

    test('a new photo is sent, and the profile of the backend is kept with '
        'its new address (no second GET)', () async {
      final app = await loadedApp();
      expect(app.profile.value?.avatarUrl, isNull);

      await app.container
          .read(myProfileProvider.notifier)
          .setPhoto(photo('me.jpg'));

      expect(app.backend.photoCalls, ['me.jpg 3']);
      expect(
        app.profile.value?.avatarUrl,
        'http://localhost:8000/media/avatars/photo-1.jpg',
      );
      // The rest of the profile is the one of the backend.
      expect(app.profile.value?.displayName, 'Maya Lin');
      expect(app.backend.log.last, 'PUT users/me/avatar/ Bearer access-1');
      expect(app.backend.profileCalls, 1);
    });

    test('a second photo has another address (the phones keep a picture by '
        'its address)', () async {
      final app = await loadedApp();
      final notifier = app.container.read(myProfileProvider.notifier);

      await notifier.setPhoto(photo('one.jpg'));
      final first = app.profile.value?.avatarUrl;
      await notifier.setPhoto(photo('two.jpg'));

      expect(app.profile.value?.avatarUrl, isNot(first));
    });

    test('removing the photo keeps the profile with no address', () async {
      final app = await loadedApp();
      final notifier = app.container.read(myProfileProvider.notifier);
      await notifier.setPhoto(photo('me.jpg'));
      expect(app.profile.value?.avatarUrl, isNotNull);

      await notifier.removePhoto();

      expect(app.profile.value?.avatarUrl, isNull);
      expect(app.backend.photoCalls.last, 'removed');
      expect(app.backend.log.last, 'DELETE users/me/avatar/ Bearer access-1');
      expect(app.profile.value?.displayName, 'Maya Lin');
    });

    test('a file that is not a picture is thrown with the sentence of the '
        'backend, and the profile does not change', () async {
      final app = await loadedApp();
      final before = app.profile.value;

      await expectLater(
        app.container
            .read(myProfileProvider.notifier)
            .setPhoto(photo('notes.txt')),
        throwsA(
          isA<ApiException>()
              .having((e) => e.kind, 'kind', ApiErrorKind.invalid)
              .having(
                (e) => e.fieldErrors['avatar'],
                'sentence',
                'This file is not a picture. Use a JPEG, PNG, WebP or GIF.',
              ),
        ),
      );

      expect(app.profile.value, before);
      expect(app.profile.hasError, isFalse);
    });

    test(
      'the server is down: the problem is thrown and the profile stays',
      () async {
        final backend = FakeAuthBackend();
        final app = await loadedApp(backend: backend);
        final before = app.profile.value;
        backend.photoAnswer = (options) async {
          throw DioException.connectionError(
            requestOptions: options,
            reason: 'The server is off (a fake, for the test).',
          );
        };

        await expectLater(
          app.container
              .read(myProfileProvider.notifier)
              .setPhoto(photo('me.jpg')),
          throwsA(
            isA<ApiException>().having(
              (e) => e.kind,
              'kind',
              ApiErrorKind.noNetwork,
            ),
          ),
        );
        await expectLater(
          app.container.read(myProfileProvider.notifier).removePhoto(),
          throwsA(isA<ApiException>()),
        );

        expect(app.profile.value, before);
      },
    );

    test('a user who logs out while the photo goes does not break anything, '
        'and the old answer is lost', () async {
      final answer = Completer<void>();
      final backend = FakeAuthBackend();
      final app = await loadedApp(backend: backend);
      backend.photoAnswer = (options) async {
        await answer.future;
        return jsonAnswer(
          '{"id": "u1", "email": "maya@studio.cc", '
          '"display_name": "Late answer"}',
          200,
        );
      };

      final sending = app.container
          .read(myProfileProvider.notifier)
          .setPhoto(photo('me.jpg'));
      await pumpEventQueue();
      await app.container.read(authControllerProvider.notifier).signOut();
      await pumpEventQueue();
      answer.complete();
      await sending;
      await pumpEventQueue();

      expect(app.profile.value?.displayName, isNot('Late answer'));
    });
  });

  group('who is logged in', () {
    test('a reload that started for the first user does not put its answer in '
        'the profile of the second user', () async {
      final answer = Completer<void>();
      final backend = FakeAuthBackend();
      var calls = 0;
      backend.profileAnswer = (options) async {
        calls++;
        // The 2nd call is the reload of the first user: it answers late.
        if (calls == 2) await answer.future;
        return jsonAnswer(jsonEncode(backend.profile), 200);
      };
      final app = await _start(backend: backend);
      app.container.listen(myProfileProvider, (_, _) {});
      await app.loaded();
      expect(app.profile.value?.displayName, 'Maya Lin');

      final reloading = app.container.read(myProfileProvider.notifier).reload();
      await pumpEventQueue();
      await app.container.read(authControllerProvider.notifier).signOut();
      await pumpEventQueue();
      backend
        ..profile = {...sampleProfile(), 'display_name': 'Bob'}
        ..validAccess = 'access-9'
        ..validRefresh = 'refresh-9';
      await app.container.read(authControllerProvider.notifier).signIn(_bob);
      await pumpEventQueue();
      await app.loaded();
      expect(app.profile.value?.displayName, 'Bob');

      // The answer of the first user comes now (it is the profile of Bob in this
      // fake, so we change it to be sure that it is not shown).
      backend.profile = {...sampleProfile(), 'display_name': 'First user'};
      answer.complete();
      await reloading;
      await pumpEventQueue();

      expect(app.profile.value?.displayName, 'Bob');
    });

    test('a log out and a log in as another user load the profile again '
        '(the first profile is never shown to the second user)', () async {
      final app = await _start();
      app.container.listen(myProfileProvider, (_, _) {}); // keep it alive
      await app.loaded();
      expect(app.profile.value?.displayName, 'Maya Lin');

      await app.container.read(authControllerProvider.notifier).signOut();
      await pumpEventQueue();
      app.backend
        ..profile = {
          ...sampleProfile(),
          'display_name': 'Bob',
          'email': 'bob@42.fr',
        }
        ..validAccess = 'access-9'
        ..validRefresh = 'refresh-9';
      await app.container.read(authControllerProvider.notifier).signIn(_bob);
      await pumpEventQueue();
      await app.loaded();

      expect(app.profile.value?.displayName, 'Bob');
      expect(app.profile.value?.email, 'bob@42.fr');
      expect(app.backend.log.last, 'GET users/me/ Bearer access-9');
    });

    test(
      'a renewed token (the same user) does not load the profile again',
      () async {
        final app = await _start();
        app.container.listen(myProfileProvider, (_, _) {});
        await app.loaded();
        expect(app.backend.profileCalls, 1);

        // The interceptor renews the login: new tokens, the same user.
        await app.container
            .read(authControllerProvider.notifier)
            .signIn(
              const AuthSession(
                accessToken: 'access-2',
                refreshToken: 'refresh-2',
              ),
            );
        await pumpEventQueue();
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(app.backend.profileCalls, 1);
        expect(app.profile.value?.displayName, 'Maya Lin');
      },
    );

    test(
      'a new server address loads the profile again, from the new server',
      () async {
        final app = await _start();
        app.container.listen(myProfileProvider, (_, _) {});
        await app.loaded();
        expect(app.backend.profileCalls, 1);

        await app.container
            .read(serverAddressProvider.notifier)
            .save('http://192.168.1.20:8000');
        await pumpEventQueue();
        await app.loaded();

        expect(app.backend.profileCalls, 2);
        expect(
          app.backend.adapter.requests.last.uri.toString(),
          startsWith('http://192.168.1.20:8000/api/'),
        );
      },
    );
  });
}
