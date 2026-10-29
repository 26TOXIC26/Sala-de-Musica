import 'package:flutter_riverpod/flutter_riverpod.dart';

/// An email that waits for the user to open its link, and the secret that lets this phone
/// go on when they do (gap G27 in `plan.md`).
///
/// Register makes one (`AuthRepository.register`), and so does Log in when the email is
/// not verified yet (the 403). The Verify email page reads it.
class PendingVerification {
  const PendingVerification({required this.email, this.waitToken});

  /// The email, as the backend saved it.
  final String email;

  /// The secret of this phone. The page sends it to the backend to ask if the link was
  /// opened, and the backend gives the login back when it was. It is `null` when the
  /// backend gave none (an older backend): then the page cannot go on by itself, and the
  /// user logs in after they open the link.
  final String? waitToken;

  @override
  bool operator ==(Object other) {
    return other is PendingVerification &&
        other.email == email &&
        other.waitToken == waitToken;
  }

  @override
  int get hashCode => Object.hash(email, waitToken);

  /// The secret must not be written in a log.
  @override
  String toString() => 'PendingVerification($email, secret hidden)';
}

/// Holds the [PendingVerification] between the page that made it (Register or Log in) and
/// the Verify email page.
///
/// It lives in memory only: the secret is never saved on the phone, and never put in the
/// address of a page. (A page that is loaded again in a browser has no secret, and then
/// the Verify page asks the user to log in after the link.)
class PendingVerificationNotifier extends Notifier<PendingVerification?> {
  @override
  PendingVerification? build() => null;

  /// A new email waits for its link.
  void set(PendingVerification pending) => state = pending;

  /// Nothing waits any more (the login was made, or the secret is dead).
  void clear() => state = null;
}

/// `ref.read(pendingVerificationProvider)` is what waits, or `null`.
final pendingVerificationProvider =
    NotifierProvider<PendingVerificationNotifier, PendingVerification?>(
      PendingVerificationNotifier.new,
    );
