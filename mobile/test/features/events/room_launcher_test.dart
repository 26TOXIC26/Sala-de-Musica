import 'dart:convert';

import 'package:app/core/api/api_client.dart';
import 'package:app/core/api/api_exception.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:app/core/location/distance.dart';
import 'package:app/data/auth_controller.dart';
import 'package:app/data/auth_session.dart';
import 'package:app/data/events_controller.dart';
import 'package:app/data/token_store.dart';
import 'package:app/features/events/create_room_draft.dart';
import 'package:app/features/events/create_room_draft_provider.dart';
import 'package:app/features/events/room_launcher.dart';
import 'package:app/features/events/voting_rule.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/memory_token_store.dart';
import '../../helpers/pump_app.dart';

// What happens when the user launches a room (mini phase 4.12): the room is sent with
// `POST events/`; when it is made the form is cleared and the Events lists load again;
// when the backend says no nothing changes.

const _alice = AuthSession(accessToken: 'access-1', refreshToken: 'refresh-1');

final _start = DateTime(2026, 10, 25, 21);
final _end = DateTime(2026, 10, 26, 2);

class _App {
  _App(this.container, this.backend);

  final ProviderContainer container;
  final FakeAuthBackend backend;

  RoomLauncher get launcher => container.read(roomLauncherProvider);
  CreateRoomDraft get draft => container.read(createRoomDraftProvider);
}

Future<_App> _start0({FakeAuthBackend? backend}) async {
  final fake = backend ?? FakeAuthBackend();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(await fakePreferences()),
      clientInfoProvider.overrideWithValue(fakeClientInfo),
      httpClientAdapterProvider.overrideWithValue(fake.adapter),
      tokenStoreProvider.overrideWithValue(MemoryTokenStore(_alice)),
    ],
  );
  addTearDown(container.dispose);
  await container.read(authControllerProvider.future);
  return _App(container, fake);
}

CreateRoomDraft _draft({
  String title = '  Midnight Grooves  ',
  String description = ' Soul all night ',
  VotingRule rule = VotingRule.everyone,
  GeoPoint? position,
  bool isPublic = true,
  double radius = 50,
}) {
  return CreateRoomDraft(
    title: title,
    description: description,
    start: _start,
    end: _end,
    rule: rule,
    position: position,
    isPublic: isPublic,
    radiusMeters: radius,
  );
}

void main() {
  group('a room that is made', () {
    test(
      'is sent with POST events/ and the launcher gives the new event',
      () async {
        final app = await _start0();

        final event = await app.launcher.launch(_draft());

        expect(app.backend.createdEvents, hasLength(1));
        expect(app.backend.log, contains('POST events/ Bearer access-1'));
        expect(event.title, 'Midnight Grooves');
        expect(event.id, isNotEmpty);
      },
    );

    test('is sent with the values of the draft: trimmed texts, the two licenses of '
        'the rule, the place, the times in UTC', () async {
      final app = await _start0();

      await app.launcher.launch(
        _draft(
          rule: VotingRule.locationAndTime,
          position: const GeoPoint(48.8966, 2.3184),
          radius: 80,
        ),
      );

      final body = app.backend.createdEvents.single;
      expect(body['title'], 'Midnight Grooves');
      expect(body['description'], 'Soul all night');
      expect(body['is_public'], isTrue);
      expect(body['requires_invite_license'], isFalse);
      expect(body['requires_geo_time_license'], isTrue);
      expect(body['geo_latitude'], 48.8966);
      expect(body['geo_longitude'], 2.3184);
      expect(body['geo_radius_meters'], 80.0);
      expect(body['time_window_start'], _start.toUtc().toIso8601String());
      expect(body['time_window_end'], _end.toUtc().toIso8601String());
    });

    test('a private room is sent with no license, whatever rule was chosen '
        '(everyone in the room votes)', () async {
      final app = await _start0();

      await app.launcher.launch(
        _draft(
          rule: VotingRule.locationAndTime,
          position: const GeoPoint(48.8966, 2.3184),
          radius: 80,
          isPublic: false,
        ),
      );

      final body = app.backend.createdEvents.single;
      expect(body['is_public'], isFalse);
      expect(body['requires_invite_license'], isFalse);
      expect(body['requires_geo_time_license'], isFalse);
      expect(body['geo_radius_meters'], isNull);
    });

    test('clears the form: the next Create Room starts empty', () async {
      final app = await _start0();
      app.container.read(createRoomDraftProvider.notifier).setTitle('Kept');
      expect(app.draft.title, 'Kept');

      await app.launcher.launch(app.draft.copyWith(start: _start, end: _end));

      expect(app.draft.title, '');
    });

    test('loads the events again, so the new room is in the list', () async {
      final app = await _start0();
      app.container.listen(eventsProvider, (_, _) {});
      await pumpEventQueue();
      expect(app.backend.eventsCalls, 1);

      await app.launcher.launch(_draft());
      await pumpEventQueue();

      expect(app.backend.eventsCalls, 2);
      final titles = app.container
          .read(eventsProvider)
          .value
          ?.events
          .map((e) => e.title);
      expect(titles, contains('Midnight Grooves'));
    });

    test(
      'a room for the rule Invited only has its license and no radius',
      () async {
        final app = await _start0();

        await app.launcher.launch(_draft(rule: VotingRule.invitedOnly));

        final body = app.backend.createdEvents.single;
        expect(body['requires_invite_license'], isTrue);
        expect(body['requires_geo_time_license'], isFalse);
        expect(body.containsKey('geo_radius_meters'), isFalse);
      },
    );
  });

  group('a room that is refused', () {
    test('throws the sentence of the backend', () async {
      final backend = FakeAuthBackend()
        ..createEventAnswer = (options) async => jsonAnswer(
          jsonEncode({
            'title': ['Ensure this field has no more than 200 characters.'],
          }),
          400,
        );
      final app = await _start0(backend: backend);

      await expectLater(
        app.launcher.launch(_draft()),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'Ensure this field has no more than 200 characters.',
          ),
        ),
      );
    });

    test(
      'changes nothing: the form keeps its values and the lists are not loaded '
      'again',
      () async {
        final backend = FakeAuthBackend()
          ..createEventAnswer = (options) async =>
              jsonAnswer('{"title": ["No."]}', 400);
        final app = await _start0(backend: backend);
        app.container.listen(eventsProvider, (_, _) {});
        await pumpEventQueue();
        app.container.read(createRoomDraftProvider.notifier).setTitle('Kept');
        final callsBefore = app.backend.eventsCalls;

        await expectLater(
          app.launcher.launch(app.draft),
          throwsA(isA<ApiException>()),
        );
        await pumpEventQueue();

        expect(app.draft.title, 'Kept');
        expect(app.backend.eventsCalls, callsBefore);
      },
    );

    test(
      'a server that is off is thrown, and the form keeps its values',
      () async {
        final backend = FakeAuthBackend()
          ..createEventAnswer = (options) async =>
              throw StateError('the server is off');
        final app = await _start0(backend: backend);
        app.container.read(createRoomDraftProvider.notifier).setTitle('Kept');

        await expectLater(app.launcher.launch(app.draft), throwsA(anything));

        expect(app.draft.title, 'Kept');
      },
    );
  });
}
