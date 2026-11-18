import 'package:flutter_riverpod/flutter_riverpod.dart';

class PendingVerification {
  const PendingVerification({required this.email, this.waitToken});

  final String email;

  final String? waitToken;

  @override
  bool operator ==(Object other) {
    return other is PendingVerification &&
        other.email == email &&
        other.waitToken == waitToken;
  }

  @override
  int get hashCode => Object.hash(email, waitToken);

  @override
  String toString() => 'PendingVerification($email, secret hidden)';
}

class PendingVerificationNotifier extends Notifier<PendingVerification?> {
  @override
  PendingVerification? build() => null;

  void set(PendingVerification pending) => state = pending;

  void clear() => state = null;
}

final pendingVerificationProvider =
    NotifierProvider<PendingVerificationNotifier, PendingVerification?>(
      PendingVerificationNotifier.new,
    );
