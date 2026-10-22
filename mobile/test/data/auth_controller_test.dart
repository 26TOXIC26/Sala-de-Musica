import 'dart:async';

import 'package:app/data/auth_controller.dart';
import 'package:app/data/auth_session.dart';
import 'package:app/data/token_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/memory_token_store.dart';

const _session = AuthSession(
  accessToken: 'access-1',
  refreshToken: 'refresh-1',
);
const _other = AuthSession(accessToken: 'access-2', refreshToken: 'refresh-2');

/// A container (the box that holds the providers) that uses [store].
ProviderContainer _container(TokenStore store) {
  final container = ProviderContainer(
    overrides: [tokenStoreProvider.overrideWithValue(store)],
  );
  addTearDown(container.dispose);
  return container;
}

/// A store that holds the answer of `read` until [_gate] is open.
class _SlowStore extends MemoryTokenStore {
  _SlowStore(this._gate, AuthSession? saved) : super(saved);

  final Future<void> _gate;

  @override
  Future<AuthSession?> read() async {
    await _gate;
    return super.read();
  }
}

void main() {
  group('at the start', () {
    test('the state is loading, until the saved login is read', () async {
      final container = _container(MemoryTokenStore());

      expect(
        container.read(authControllerProvider),
        isA<AsyncLoading<AuthSession?>>(),
      );

      await container.read(authControllerProvider.future);
      expect(
        container.read(authControllerProvider),
        isA<AsyncData<AuthSession?>>(),
      );
    });

    test('nothing saved: the user is not signed in', () async {
      final container = _container(MemoryTokenStore());

      expect(await container.read(authControllerProvider.future), isNull);
    });

    test('a saved login: the user is signed in', () async {
      final container = _container(MemoryTokenStore(_session));

      expect(await container.read(authControllerProvider.future), _session);
    });
  });

  group('signIn', () {
    test('saves the login and says that the user is signed in', () async {
      final store = MemoryTokenStore();
      final container = _container(store);
      await container.read(authControllerProvider.future);

      await container.read(authControllerProvider.notifier).signIn(_session);

      expect(store.session, _session);
      expect(container.read(authControllerProvider).value, _session);
    });

    test('a second sign in replaces the first', () async {
      final store = MemoryTokenStore();
      final container = _container(store);
      await container.read(authControllerProvider.future);
      final controller = container.read(authControllerProvider.notifier);

      await controller.signIn(_session);
      await controller.signIn(_other);

      expect(store.session, _other);
      expect(container.read(authControllerProvider).value, _other);
    });

    test('a sign in while the saved login is still being read wins', () async {
      // The store answers when we say so. The saved login is old news.
      final gate = Completer<void>();
      final store = _SlowStore(gate.future, _other);
      final container = _container(store);

      // This starts the read, and it is not finished.
      final controller = container.read(authControllerProvider.notifier);
      await controller.signIn(_session);
      gate.complete();
      await container.read(authControllerProvider.future);
      await pumpEventQueue();

      // The new login was not replaced by the old one that came late.
      expect(container.read(authControllerProvider).value, _session);
    });

    test('tells the widgets that watch it', () async {
      final container = _container(MemoryTokenStore());
      await container.read(authControllerProvider.future);
      final seen = <AuthSession?>[];
      container.listen(
        authControllerProvider,
        (before, after) => seen.add(after.value),
      );

      await container.read(authControllerProvider.notifier).signIn(_session);
      await container.read(authControllerProvider.notifier).signOut();

      expect(seen, [_session, null]);
    });
  });

  group('session', () {
    test('is the login that the app has now, or null', () async {
      final container = _container(MemoryTokenStore());
      await container.read(authControllerProvider.future);
      final controller = container.read(authControllerProvider.notifier);

      expect(controller.session, isNull);
      await controller.signIn(_session);
      expect(controller.session, _session);
      await controller.signOut();
      expect(controller.session, isNull);
    });
  });

  group('signOut', () {
    test(
      'removes the saved login and says that the user is signed out',
      () async {
        final store = MemoryTokenStore(_session);
        final container = _container(store);
        await container.read(authControllerProvider.future);

        await container.read(authControllerProvider.notifier).signOut();

        expect(store.session, isNull);
        expect(store.clears, 1);
        expect(container.read(authControllerProvider).value, isNull);
      },
    );
  });

  group('a restart of the app', () {
    test('reads back the login that was saved before', () async {
      final store = MemoryTokenStore();

      // The first run: the user signs in.
      final first = ProviderContainer(
        overrides: [tokenStoreProvider.overrideWithValue(store)],
      );
      await first.read(authControllerProvider.future);
      await first.read(authControllerProvider.notifier).signIn(_session);
      first.dispose(); // the app is closed

      // The second run: a new container, the same storage.
      final second = _container(store);
      expect(await second.read(authControllerProvider.future), _session);
    });

    test('after a sign out, the next start has no login', () async {
      final store = MemoryTokenStore(_session);
      final first = ProviderContainer(
        overrides: [tokenStoreProvider.overrideWithValue(store)],
      );
      await first.read(authControllerProvider.future);
      await first.read(authControllerProvider.notifier).signOut();
      first.dispose();

      final second = _container(store);
      expect(await second.read(authControllerProvider.future), isNull);
    });
  });

  group('a storage that has a problem', () {
    test(
      'cannot be read: the user is signed out, and the app starts',
      () async {
        final container = _container(BrokenTokenStore());

        expect(await container.read(authControllerProvider.future), isNull);
      },
    );

    test(
      'cannot be written: the user is still signed in for this run',
      () async {
        final container = _container(BrokenTokenStore());
        await container.read(authControllerProvider.future);

        await container.read(authControllerProvider.notifier).signIn(_session);

        expect(container.read(authControllerProvider).value, _session);
      },
    );

    test('cannot be cleaned: the user is signed out anyway', () async {
      final container = _container(BrokenTokenStore());
      await container.read(authControllerProvider.future);
      await container.read(authControllerProvider.notifier).signIn(_session);

      await container.read(authControllerProvider.notifier).signOut();

      expect(container.read(authControllerProvider).value, isNull);
    });

    testWidgets('does not answer: the app does not wait for ever', (
      tester,
    ) async {
      final container = _container(HangingTokenStore());

      final login = container.read(authControllerProvider.future);
      // `testWidgets` has a fake clock: we move it forward.
      await tester.pump(savedLoginTimeout + const Duration(seconds: 1));

      expect(await login, isNull);
    });
  });
}
