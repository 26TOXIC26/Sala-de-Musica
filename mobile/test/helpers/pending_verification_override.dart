import 'package:app/data/pending_verification.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

class _SeededPending extends PendingVerificationNotifier {
  _SeededPending(this._seed);

  final PendingVerification? _seed;

  @override
  PendingVerification? build() => _seed;
}

Override pendingVerification(PendingVerification? pending) {
  return pendingVerificationProvider.overrideWith(
    () => _SeededPending(pending),
  );
}
