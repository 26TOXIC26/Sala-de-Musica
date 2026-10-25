import 'package:app/core/clock/clock.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:app/core/api/api_client.dart';
import 'package:app/core/location/distance.dart';
import 'package:app/data/auth_controller.dart';
import 'package:app/data/auth_session.dart';
import 'package:app/data/token_store.dart';
import 'package:app/features/events/create_room_draft_provider.dart';
import 'package:app/features/events/voting_rule.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/memory_token_store.dart';
import '../../helpers/pump_app.dart';

// The draft of the room that the user is making (mini phase 4.10): it starts at the
// next full hour, it changes through its methods, it is kept while the app runs, and it
// starts again for another user.

const _alice = AuthSession(accessToken: 'access-1', refreshToken: 'refresh-1');

Future<ProviderContainer> _start({DateTime? now}) async {
  final backend = FakeAuthBackend();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(await fakePreferences()),
      clientInfoProvider.overrideWithValue(fakeClientInfo),
      httpClientAdapterProvider.overrideWithValue(backend.adapter),
      tokenStoreProvider.overrideWithValue(MemoryTokenStore(_alice)),
      clockProvider.overrideWithValue(
        () => now ?? DateTime(2026, 10, 25, 20, 30),
      ),
    ],
  );
  addTearDown(container.dispose);
  await container.read(authControllerProvider.future);
  return container;
}

void main() {
  group('a new draft', () {
    test('starts at the next full hour and closes 5 hours later', () async {
      final container = await _start();

      final draft = container.read(createRoomDraftProvider);

      expect(draft.start, DateTime(2026, 10, 25, 21));
      expect(draft.end, DateTime(2026, 10, 26, 2));
    });

    test('the next full hour after 23:30 is after midnight', () async {
      final container = await _start(now: DateTime(2026, 10, 25, 23, 30));

      final draft = container.read(createRoomDraftProvider);

      expect(draft.start, DateTime(2026, 10, 26));
      expect(draft.end, DateTime(2026, 10, 26, 5));
    });

    test('at 9:00 sharp the next full hour is 10:00', () async {
      final container = await _start(now: DateTime(2026, 10, 25, 9));

      expect(
        container.read(createRoomDraftProvider).start,
        DateTime(2026, 10, 25, 10),
      );
    });

    test(
      'has no title, is public, is for everyone, has 50 meters and no place',
      () async {
        final container = await _start();

        final draft = container.read(createRoomDraftProvider);

        expect(draft.title, '');
        expect(draft.description, '');
        expect(draft.isPublic, isTrue);
        expect(draft.rule, VotingRule.everyone);
        expect(draft.radiusMeters, 50);
        expect(draft.position, isNull);
      },
    );
  });

  group('the changes', () {
    test('title, description, public, rule and radius', () async {
      final container = await _start();
      final notifier = container.read(createRoomDraftProvider.notifier);

      notifier.setTitle('Midnight Grooves');
      notifier.setDescription('Soul all night');
      notifier.setPublic(false);
      notifier.setRule(VotingRule.invitedOnly);
      notifier.setRadius(80);
      final draft = container.read(createRoomDraftProvider);

      expect(draft.title, 'Midnight Grooves');
      expect(draft.description, 'Soul all night');
      expect(draft.isPublic, isFalse);
      expect(draft.rule, VotingRule.invitedOnly);
      expect(draft.radiusMeters, 80);
    });

    test('a change keeps the others', () async {
      final container = await _start();
      final notifier = container.read(createRoomDraftProvider.notifier);
      notifier.setTitle('A');

      notifier.setDescription('B');

      expect(container.read(createRoomDraftProvider).title, 'A');
    });

    test(
      'a new start: the close moves with it, the event keeps its length',
      () async {
        final container = await _start();
        final notifier = container.read(createRoomDraftProvider.notifier);

        notifier.setStart(DateTime(2026, 10, 27, 18));
        final draft = container.read(createRoomDraftProvider);

        expect(draft.start, DateTime(2026, 10, 27, 18));
        expect(draft.end, DateTime(2026, 10, 27, 23));
      },
    );

    test('a new start after a shorter event keeps that length', () async {
      final container = await _start();
      final notifier = container.read(createRoomDraftProvider.notifier);
      notifier.setEnd(DateTime(2026, 10, 25, 22, 30));

      notifier.setStart(DateTime(2026, 10, 26, 10));

      expect(
        container.read(createRoomDraftProvider).end,
        DateTime(2026, 10, 26, 11, 30),
      );
    });

    test('a new start when the event had no length: 5 hours', () async {
      final container = await _start();
      final notifier = container.read(createRoomDraftProvider.notifier);
      notifier.setEnd(DateTime(2026, 10, 25, 20)); // before the start: wrong

      notifier.setStart(DateTime(2026, 10, 26, 10));

      expect(
        container.read(createRoomDraftProvider).end,
        DateTime(2026, 10, 26, 15),
      );
    });

    test('a new start when the close is the start itself: 5 hours', () async {
      final container = await _start();
      final notifier = container.read(createRoomDraftProvider.notifier);
      notifier.setEnd(DateTime(2026, 10, 25, 21)); // the start: length 0

      notifier.setStart(DateTime(2026, 10, 26, 10));

      expect(
        container.read(createRoomDraftProvider).end,
        DateTime(2026, 10, 26, 15),
      );
    });

    test('a new close can be wrong: the problem says it', () async {
      final container = await _start();
      final notifier = container.read(createRoomDraftProvider.notifier);
      notifier.setTitle('x');

      notifier.setEnd(DateTime(2026, 10, 25, 20));

      expect(
        container.read(createRoomDraftProvider).problems.time,
        'It must close after it starts.',
      );
    });

    test('the place can be set and taken away', () async {
      final container = await _start();
      final notifier = container.read(createRoomDraftProvider.notifier);
      notifier.setTitle('Kept');

      notifier.setPosition(const GeoPoint(48.8966, 2.3184));
      expect(
        container.read(createRoomDraftProvider).position,
        const GeoPoint(48.8966, 2.3184),
      );

      notifier.clearPosition();
      expect(container.read(createRoomDraftProvider).position, isNull);
      expect(container.read(createRoomDraftProvider).title, 'Kept');
    });
  });

  group('the draft is kept', () {
    test('another reader of the provider sees the same draft', () async {
      final container = await _start();
      container.read(createRoomDraftProvider.notifier).setTitle('Kept');

      expect(container.read(createRoomDraftProvider).title, 'Kept');
      expect(container.read(createRoomDraftProvider).title, 'Kept');
    });

    test(
      'a renewed token (the same user) does not start a new draft',
      () async {
        final container = await _start();
        container.listen(createRoomDraftProvider, (_, _) {});
        container.read(createRoomDraftProvider.notifier).setTitle('Kept');

        await container
            .read(authControllerProvider.notifier)
            .signIn(
              const AuthSession(
                accessToken: 'access-2',
                refreshToken: 'refresh-2',
              ),
            );
        await pumpEventQueue();

        expect(container.read(createRoomDraftProvider).title, 'Kept');
      },
    );

    test('a log out and a log in as another user start a new draft: the draft '
        'of the first user is never shown to the second one', () async {
      final container = await _start();
      container.listen(createRoomDraftProvider, (_, _) {});
      container
          .read(createRoomDraftProvider.notifier)
          .setTitle('Secret of Alice');

      await container.read(authControllerProvider.notifier).signOut();
      await pumpEventQueue();
      await container
          .read(authControllerProvider.notifier)
          .signIn(
            const AuthSession(
              accessToken: 'access-9',
              refreshToken: 'refresh-9',
            ),
          );
      await pumpEventQueue();

      expect(container.read(createRoomDraftProvider).title, '');
    });
  });
}
