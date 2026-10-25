import 'dart:async';
import 'dart:convert';

import 'package:app/core/api/api_client.dart';
import 'package:app/core/api/api_exception.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:app/data/auth_controller.dart';
import 'package:app/data/auth_session.dart';
import 'package:app/data/events_controller.dart';
import 'package:app/data/token_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_backend.dart';
import '../helpers/memory_token_store.dart';
import '../helpers/pump_app.dart';

// The events of the user (mini phase 4.6): they load when the Events tab asks for
// them, both lists together, they stay in memory, *Try again* loads them again, and a
// new login starts again from nothing.

const _alice = AuthSession(accessToken: 'access-1', refreshToken: 'refresh-1');

class _App {
  _App(this.container, this.backend);

  final ProviderContainer container;
  final FakeAuthBackend backend;

  AsyncValue<EventsData> get events => container.read(eventsProvider);

  Future<void> loaded() async {
    final giveUp = DateTime.now().add(const Duration(seconds: 3));
    while (events.isLoading && DateTime.now().isBefore(giveUp)) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    await pumpEventQueue();
  }
}

Future<_App> _start({FakeAuthBackend? backend}) async {
  final fake = backend ?? FakeAuthBackend();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(await fakePreferences()),
      clientInfoProvider.overrideWithValue(fakeClientInfo),
      httpClientAdapterProvider.overrideWithValue(fake.adapter),
      tokenStoreProvider.overrideWithValue(MemoryTokenStore(_alice)),
    ],
  );
  addTearDown(container.dispose);
  await container.read(authControllerProvider.future);
  return _App(container, fake);
}

Future<ResponseBody> _serverIsOff(RequestOptions options) async {
  throw DioException.connectionError(
    requestOptions: options,
    reason: 'The server is off (a fake, for the test).',
  );
}

void main() {
  group('loading', () {
    test('nothing is asked until a page reads the events', () async {
      final app = await _start();

      expect(app.backend.eventsCalls, 0);
      expect(app.backend.invitationsCalls, 0);
    });

    test('the events and the invitations load together', () async {
      final backend = FakeAuthBackend()
        ..invitations = [sampleEvent(id: 'i1', title: 'Midnight Grooves')];
      final app = await _start(backend: backend);

      expect(app.events.isLoading, isTrue);
      await app.loaded();

      expect(app.backend.eventsCalls, 1);
      expect(app.backend.invitationsCalls, 1);
      expect(app.events.value?.events.single.title, '42 School Rooftop Party');
      expect(app.events.value?.invitations.single.title, 'Midnight Grooves');
      expect(app.events.value?.declined, isEmpty);
    });

    test('the calls carry the token of the login', () async {
      final app = await _start();
      app.container.read(eventsProvider);
      await app.loaded();

      expect(app.backend.log, contains('GET events/ Bearer access-1'));
      expect(
        app.backend.log,
        contains('GET events/invitations/ Bearer access-1'),
      );
    });

    test('the events stay in memory: reading them again does not call the '
        'backend again', () async {
      final app = await _start();
      app.container.read(eventsProvider);
      await app.loaded();

      app.container.read(eventsProvider);
      app.container.read(eventsProvider);
      await pumpEventQueue();

      expect(app.backend.eventsCalls, 1);
      expect(app.backend.invitationsCalls, 1);
    });
  });

  group('a problem', () {
    test('the events call fails: an ApiException is the state', () async {
      final backend = FakeAuthBackend()..eventsAnswer = _serverIsOff;
      final app = await _start(backend: backend);

      app.container.read(eventsProvider);
      await app.loaded();

      expect(
        app.events.error,
        isA<ApiException>().having(
          (e) => e.kind,
          'kind',
          ApiErrorKind.noNetwork,
        ),
      );
    });

    test('the invitations call fails: the whole state is the problem (the page '
        'shows one banner)', () async {
      final backend = FakeAuthBackend()..invitationsAnswer = _serverIsOff;
      final app = await _start(backend: backend);

      app.container.read(eventsProvider);
      await app.loaded();

      expect(app.events.hasError, isTrue);
      expect(app.events.error, isA<ApiException>());
    });

    test('a login that is dead (401) says so', () async {
      final app = await _start();
      app.backend
        ..validAccess = 'other-access'
        ..validRefresh = 'other-refresh';

      app.container.read(eventsProvider);
      await app.loaded();

      expect(
        app.events.error,
        isA<ApiException>().having(
          (e) => e.kind,
          'kind',
          ApiErrorKind.unauthorized,
        ),
      );
    });
  });

  group('reload (Try again)', () {
    test(
      'after a problem the calls are made again and the events come',
      () async {
        var serverIsBack = false;
        final backend = FakeAuthBackend()
          ..eventsAnswer = (options) async {
            if (!serverIsBack) return _serverIsOff(options);
            return jsonAnswer(jsonEncode([sampleEvent(title: 'Back')]), 200);
          };
        final app = await _start(backend: backend);
        app.container.read(eventsProvider);
        await app.loaded();
        expect(app.events.hasError, isTrue);

        serverIsBack = true;
        final reloading = app.container.read(eventsProvider.notifier).reload();
        // While it works the state is `loading` (the page shows the spinner).
        expect(app.events.isLoading, isTrue);
        await reloading;

        expect(app.events.value?.events.single.title, 'Back');
        expect(app.backend.eventsCalls, 2);
      },
    );

    test('a second problem is a problem again', () async {
      final backend = FakeAuthBackend()..eventsAnswer = _serverIsOff;
      final app = await _start(backend: backend);
      app.container.read(eventsProvider);
      await app.loaded();

      await app.container.read(eventsProvider.notifier).reload();

      expect(app.events.hasError, isTrue);
      expect(app.backend.eventsCalls, 2);
    });

    test('the invitations that were declined stay declined', () async {
      final backend = FakeAuthBackend()
        ..invitations = [sampleEvent(id: 'i1', title: 'Midnight Grooves')];
      final app = await _start(backend: backend);
      app.container.listen(eventsProvider, (_, _) {});
      await app.loaded();
      app.container.read(eventsProvider.notifier).decline('i1');

      await app.container.read(eventsProvider.notifier).reload();

      expect(app.events.value?.declined, {'i1'});
      expect(app.events.value?.invitations.single.id, 'i1');
    });

    test(
      'a user who logs out while it works does not break anything',
      () async {
        final answer = Completer<void>();
        final backend = FakeAuthBackend()
          ..eventsAnswer = (options) async {
            await answer.future;
            return jsonAnswer('[]', 200);
          };
        final app = await _start(backend: backend);
        app.container.listen(eventsProvider, (_, _) {});
        final reloading = app.container.read(eventsProvider.notifier).reload();

        await app.container.read(authControllerProvider.notifier).signOut();
        await pumpEventQueue();
        answer.complete();
        await reloading;
        await pumpEventQueue();

        // The test fails by itself if an error came out of nowhere.
        expect(app.events.isLoading, isFalse);
      },
    );
  });

  group('decline', () {
    test(
      'adds the id to the declined ones and keeps everything else',
      () async {
        final backend = FakeAuthBackend()
          ..invitations = [
            sampleEvent(id: 'i1', title: 'One'),
            sampleEvent(id: 'i2', title: 'Two'),
          ];
        final app = await _start(backend: backend);
        app.container.listen(eventsProvider, (_, _) {});
        await app.loaded();

        app.container.read(eventsProvider.notifier).decline('i1');
        expect(app.events.value?.declined, {'i1'});
        app.container.read(eventsProvider.notifier).decline('i2');

        expect(app.events.value?.declined, {'i1', 'i2'});
        expect(app.events.value?.events, hasLength(1));
        expect(app.events.value?.invitations, hasLength(2));
        // Nothing is sent to the backend: it has no decline (gap G12).
        expect(
          app.backend.log.where((line) => line.startsWith('POST')),
          isEmpty,
        );
      },
    );

    test('while the events load it does nothing', () async {
      final app = await _start();
      app.container.listen(eventsProvider, (_, _) {});

      app.container.read(eventsProvider.notifier).decline('i1');
      // Nothing was made out of nothing: it still loads.
      expect(app.events.isLoading, isTrue);
      await app.loaded();

      expect(app.events.value?.declined, isEmpty);
    });
  });

  group('a new login', () {
    const bob = AuthSession(accessToken: 'access-9', refreshToken: 'refresh-9');

    test(
      'a log out and a log in as another user load the events again (the '
      'events of the first user are never shown to the second one)',
      () async {
        final app = await _start();
        app.container.listen(eventsProvider, (_, _) {}); // keep it alive
        await app.loaded();
        expect(
          app.events.value?.events.single.title,
          '42 School Rooftop Party',
        );

        await app.container.read(authControllerProvider.notifier).signOut();
        await pumpEventQueue();
        app.backend
          ..events = [sampleEvent(id: 'b1', title: 'Event of Bob')]
          ..invitations = [sampleEvent(id: 'b2', title: 'Invitation of Bob')]
          ..validAccess = 'access-9'
          ..validRefresh = 'refresh-9';
        await app.container.read(authControllerProvider.notifier).signIn(bob);
        await pumpEventQueue();
        await app.loaded();

        expect(app.events.value?.events.single.title, 'Event of Bob');
        expect(app.events.value?.invitations.single.title, 'Invitation of Bob');
        expect(app.backend.log, contains('GET events/ Bearer access-9'));
        expect(
          app.backend.log,
          contains('GET events/invitations/ Bearer access-9'),
        );
      },
    );

    test('an answer that comes late for the first user is not put in the data '
        'of the second one', () async {
      final answer = Completer<void>();
      final backend = FakeAuthBackend();
      final app = await _start(backend: backend);
      app.container.listen(eventsProvider, (_, _) {});
      await app.loaded();
      backend.eventsAnswer = (options) async {
        await answer.future;
        return jsonAnswer(jsonEncode([sampleEvent(title: 'First user')]), 200);
      };

      final reloading = app.container.read(eventsProvider.notifier).reload();
      await pumpEventQueue();
      await app.container.read(authControllerProvider.notifier).signOut();
      await pumpEventQueue();
      backend
        ..eventsAnswer = null
        ..events = [sampleEvent(id: 'b1', title: 'Event of Bob')]
        ..validAccess = 'access-9'
        ..validRefresh = 'refresh-9';
      await app.container.read(authControllerProvider.notifier).signIn(bob);
      await pumpEventQueue();
      await app.loaded();
      expect(app.events.value?.events.single.title, 'Event of Bob');

      answer.complete();
      await reloading;
      await pumpEventQueue();

      expect(app.events.value?.events.single.title, 'Event of Bob');
    });

    test(
      'a renewed token (the same user) does not load the events again',
      () async {
        final app = await _start();
        app.container.listen(eventsProvider, (_, _) {});
        await app.loaded();
        expect(app.backend.eventsCalls, 1);

        await app.container
            .read(authControllerProvider.notifier)
            .signIn(
              const AuthSession(
                accessToken: 'access-2',
                refreshToken: 'refresh-2',
              ),
            );
        await pumpEventQueue();

        expect(app.backend.eventsCalls, 1);
      },
    );
  });

  group('the server address', () {
    test(
      'a new server address loads the events again, from the new server',
      () async {
        final app = await _start();
        app.container.listen(eventsProvider, (_, _) {});
        await app.loaded();

        await app.container
            .read(serverAddressProvider.notifier)
            .save('http://192.168.1.20:8000');
        await pumpEventQueue();
        await app.loaded();

        expect(app.backend.eventsCalls, 2);
        expect(app.backend.invitationsCalls, 2);
        expect(
          app.backend.adapter.requests.last.uri.toString(),
          startsWith('http://192.168.1.20:8000/api/'),
        );
      },
    );
  });
}
