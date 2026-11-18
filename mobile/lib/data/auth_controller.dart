import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/offline/offline_cache.dart';
import 'auth_session.dart';
import 'pending_queue.dart';
import 'token_store.dart';

const Duration savedLoginTimeout = Duration(seconds: 5);

class AuthController extends AsyncNotifier<AuthSession?> {
  @override
  Future<AuthSession?> build() async {
    try {
      return await ref
          .read(tokenStoreProvider)
          .read()
          .timeout(savedLoginTimeout);
    } catch (error) {
      debugPrint('Saved login: not used ($error).');
      return null;
    }
  }

  AuthSession? get session => state.value;

  Future<void> signIn(AuthSession session) async {
    try {
      await ref.read(tokenStoreProvider).write(session);
    } catch (error) {
      debugPrint('Saved login: it could not be saved ($error).');
    }
    state = AsyncData(session);
  }

  Future<void> signOut() async {
    try {
      await ref.read(tokenStoreProvider).clear();
    } catch (error) {
      debugPrint('Saved login: it could not be removed ($error).');
    }
    try {
      await ref.read(offlineCacheProvider).clear();
      await ref.read(pendingQueueProvider.notifier).clear();
    } catch (error) {
      debugPrint('Offline copy: it could not be removed ($error).');
    }
    state = const AsyncData(null);
  }
}

final authControllerProvider =
    AsyncNotifierProvider<AuthController, AuthSession?>(AuthController.new);
