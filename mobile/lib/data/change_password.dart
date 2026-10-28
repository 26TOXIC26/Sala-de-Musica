import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_controller.dart';
import 'auth_repository.dart';

/// What the sheet *Change password* does: the change on the backend, then the
/// new login that the backend gives.
///
/// A good change ends every login of the user on the backend (gap G19): a
/// stolen login or a lost phone stops there. The answer gives this phone a new
/// login, saved here like the new tokens of a refresh, so the user stays logged
/// in.
///
/// It does not use `ref`, so a sheet that is closed while we wait cannot break
/// it (the same design as `LogOut`): the new login is saved anyway.
class ChangePassword {
  ChangePassword({required this.repository, required this.auth});

  final AuthRepository repository;
  final AuthController auth;

  /// Throws an [ApiException] when the backend refuses the change or cannot be
  /// reached; nothing is saved then.
  Future<void> run({
    required String currentPassword,
    required String newPassword,
  }) async {
    final session = await repository.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    // A backend that gives no login keeps the old one good.
    if (session != null) await auth.signIn(session);
  }
}

/// The change of the password, ready for a page to use
/// (`ref.read(changePasswordProvider)`).
final changePasswordProvider = Provider<ChangePassword>((ref) {
  return ChangePassword(
    repository: ref.watch(authRepositoryProvider),
    // The notifier is the same object for the whole life of the app, so the
    // sheet can be closed while we wait.
    auth: ref.read(authControllerProvider.notifier),
  );
});
