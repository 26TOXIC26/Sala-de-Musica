import 'package:app/data/pending_verification.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

class _SeededPending extends PendingVerificationNotifier {
  _SeededPending(this._seed);

  final PendingVerification? _seed;

  @override
  PendingVerification? build() => _seed;
}

/// Makes a test start with [pending] already waiting for its link: what Register (or Log
/// in) does just before the Verify email page opens. Give `null` to start with nothing.
///
/// ```dart
/// pumpApp(tester, overrides: [pendingVerification(const PendingVerification(email: 'maya@studio.cc', waitToken: 'secret'))])
/// ```
Override pendingVerification(PendingVerification? pending) {
  return pendingVerificationProvider.overrideWith(
    () => _SeededPending(pending),
  );
}
