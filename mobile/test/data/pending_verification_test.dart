import 'package:app/data/pending_verification.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// What waits for the link of the email: the email and the secret of this phone (gap G27).

void main() {
  const maya = PendingVerification(
    email: 'maya@studio.cc',
    waitToken: 'secret',
  );

  group('PendingVerification', () {
    test('two of them are the same when the email and the secret are', () {
      expect(
        maya,
        const PendingVerification(email: 'maya@studio.cc', waitToken: 'secret'),
      );
      expect(maya.hashCode, maya.hashCode);
      expect(
        maya,
        isNot(
          const PendingVerification(
            email: 'sam@studio.cc',
            waitToken: 'secret',
          ),
        ),
      );
      expect(
        maya,
        isNot(
          const PendingVerification(
            email: 'maya@studio.cc',
            waitToken: 'other',
          ),
        ),
      );
      expect(maya, isNot(const PendingVerification(email: 'maya@studio.cc')));
    });

    test('the secret is not written in a log', () {
      const pending = PendingVerification(
        email: 'maya@studio.cc',
        waitToken: 'k3y-of-this-phone',
      );

      expect(pending.toString(), contains('maya@studio.cc'));
      expect(pending.toString(), isNot(contains('k3y-of-this-phone')));
    });

    test('the secret may be missing (an older backend)', () {
      expect(
        const PendingVerification(email: 'maya@studio.cc').waitToken,
        isNull,
      );
    });
  });

  group('pendingVerificationProvider', () {
    test('nothing waits at the start', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(pendingVerificationProvider), isNull);
    });

    test('set holds it, clear forgets it', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      container.read(pendingVerificationProvider.notifier).set(maya);
      expect(container.read(pendingVerificationProvider), maya);

      container.read(pendingVerificationProvider.notifier).clear();
      expect(container.read(pendingVerificationProvider), isNull);
    });

    test('a new email replaces the old one', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(pendingVerificationProvider.notifier);

      notifier.set(maya);
      notifier.set(const PendingVerification(email: 'sam@studio.cc'));

      expect(
        container.read(pendingVerificationProvider),
        const PendingVerification(email: 'sam@studio.cc'),
      );
    });
  });
}
