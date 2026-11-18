import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_exception.dart';
import 'auth_controller.dart';
import 'auth_repository.dart';

enum LoginStatus { checking, signedIn, unreachable, signedOut }

final loginCheckProvider = FutureProvider<bool>((ref) async {
  final login = await ref.read(authControllerProvider.future);
  if (login == null) return true;

  try {
    await ref.read(authRepositoryProvider).checkLogin();
  } catch (error) {
    final problem = ApiException.from(error);
    if (problem.kind == ApiErrorKind.unauthorized) {
      await ref.read(authControllerProvider.notifier).signOut();
    } else if (problem.kind == ApiErrorKind.noNetwork ||
        problem.kind == ApiErrorKind.timeout) {
      debugPrint('Login check: no answer (${problem.kind.name}). Login kept.');
      return false;
    } else {
      debugPrint('Login check: not made (${problem.kind.name}). Login kept.');
    }
  }
  return true;
});

class ContinueOffline extends Notifier<bool> {
  @override
  bool build() => false;

  void choose() => state = true;
}

final continueOfflineProvider = NotifierProvider<ContinueOffline, bool>(
  ContinueOffline.new,
);

final loginStatusProvider = Provider<LoginStatus>((ref) {
  final login = ref.watch(authControllerProvider);
  final check = ref.watch(loginCheckProvider);

  if (!login.hasValue) return LoginStatus.checking;
  if (login.value == null) return LoginStatus.signedOut;
  if (!check.hasValue) return LoginStatus.checking;
  final offline = ref.watch(continueOfflineProvider);
  return check.value! || offline
      ? LoginStatus.signedIn
      : LoginStatus.unreachable;
});
