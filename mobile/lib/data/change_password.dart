import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_controller.dart';
import 'auth_repository.dart';

class ChangePassword {
  ChangePassword({required this.repository, required this.auth});

  final AuthRepository repository;
  final AuthController auth;

  Future<void> run({
    required String currentPassword,
    required String newPassword,
  }) async {
    final session = await repository.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    if (session != null) await auth.signIn(session);
  }
}

final changePasswordProvider = Provider<ChangePassword>((ref) {
  return ChangePassword(
    repository: ref.watch(authRepositoryProvider),
    auth: ref.read(authControllerProvider.notifier),
  );
});
