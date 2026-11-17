import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/offline/offline_cache.dart';
import 'auth_session.dart';
import 'pending_queue.dart';
import 'token_store.dart';

/// How long the app waits for the saved login at the start. A storage that
/// does not answer must not keep the user on a blank screen for ever.
const Duration savedLoginTimeout = Duration(seconds: 5);

/// Knows if the user is signed in, and changes that.
///
/// A *notifier* is an object that **holds a value** (here the login of the user)
/// and has **methods that change it** (`signIn`, `signOut`). Widgets *watch* it
/// through a provider: when the value changes, they are drawn again.
///
/// This one is an `AsyncNotifier`: its value is not ready at once, because the
/// saved login is read from the phone (that takes a moment). While it reads,
/// the state is `AsyncLoading`. Then it is `AsyncData(session)` when the user is
/// signed in, and `AsyncData(null)` when not.
///
/// ```dart
/// final login = ref.watch(authControllerProvider).value; // null: signed out
/// await ref.read(authControllerProvider.notifier).signIn(session);
/// await ref.read(authControllerProvider.notifier).signOut();
/// ```
class AuthController extends AsyncNotifier<AuthSession?> {
  /// Runs when the provider is used for the first time: it reads the saved
  /// login. (After a restart of the app, this is what brings the user back.)
  @override
  Future<AuthSession?> build() async {
    try {
      return await ref
          .read(tokenStoreProvider)
          .read()
          .timeout(savedLoginTimeout);
    } catch (error) {
      // The storage failed or did not answer: signed out, and the app starts.
      debugPrint('Saved login: not used ($error).');
      return null;
    }
  }

  /// The user is verified or logged in: save the login, and say so.
  /// The login that the app has now, or `null` (signed out, or the saved login
  /// is not read yet).
  AuthSession? get session => state.value;

  Future<void> signIn(AuthSession session) async {
    try {
      await ref.read(tokenStoreProvider).write(session);
    } catch (error) {
      // The user stays signed in until the app closes. At the next start they
      // will have to log in again.
      debugPrint('Saved login: it could not be saved ($error).');
    }
    state = AsyncData(session);
  }

  /// The user logs out (or the refresh failed): forget the login.
  Future<void> signOut() async {
    try {
      await ref.read(tokenStoreProvider).clear();
    } catch (error) {
      debugPrint('Saved login: it could not be removed ($error).');
    }
    // What the phone kept for offline use (the saved playlists and events, the changes that
    // wait to be sent) belongs to this login: the next user must never see it (bonus VI.4).
    try {
      await ref.read(offlineCacheProvider).clear();
      await ref.read(pendingQueueProvider.notifier).clear();
    } catch (error) {
      debugPrint('Offline copy: it could not be removed ($error).');
    }
    state = const AsyncData(null);
  }
}

/// The login of the user: `ref.watch(authControllerProvider)`.
final authControllerProvider =
    AsyncNotifierProvider<AuthController, AuthSession?>(AuthController.new);
