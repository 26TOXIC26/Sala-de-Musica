import 'package:app/core/api/api_client.dart';
import 'package:app/core/offline/server_reachability.dart';
import 'package:app/core/realtime/link_health.dart';
import 'package:app/data/login_status.dart';
import 'package:app/data/offline_sync.dart';
import 'package:app/data/pending_change.dart';
import 'package:app/data/pending_queue.dart';
import 'package:app/data/track.dart';
import 'package:app/shared/widgets/offline_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/offline_world.dart';

// The pill of the offline mode (bonus VI.4): what the user sees when the server cannot be
// reached, while the changes go out, and after.
//
// A widget test runs in fake time: everything that talks to the fake network is done inside
// `tester.runAsync` (real time), and the widgets are pumped outside of it.

const _song = Track(id: '9', title: 'Blinding Lights', artist: 'The Weeknd');

PendingChange _change(String id) => PendingChange.add(
  id: id,
  playlistId: seedPlaylistId,
  playlistTitle: 'Late Night Coding Radio',
  track: _song,
  createdAt: DateTime(2026, 11, 17),
);

/// The app has no answer from the server any more.
Future<void> _goOffline(OfflineWorld world) async {
  world.network.down = true;
  await world.container
      .read(dioProvider)
      .get<Object?>('playlists/')
      .then((_) {}, onError: (_) {});
}

/// A world where the user is in the app (the check of the login found the server), one change
/// waits, and now the server cannot be reached.
Future<OfflineWorld> _worldOffline() async {
  final world = await startOfflineWorld();
  await world.container.read(loginCheckProvider.future);
  // The synchronisation starts here, in real time (not in the fake time of the widget test).
  world.container.read(offlineSyncProvider);
  await world.container.read(pendingQueueProvider.notifier).add(_change('a'));
  await _goOffline(world);
  await pumpEventQueue(times: 40);
  return world;
}

/// Lets what the fake network started come through. A call made by a widget (a tap) runs in the
/// fake time of the test and is moved by `pump`; a call made by the world runs in real time.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.runAsync(() => pumpEventQueue(times: 10));
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _openLayer(WidgetTester tester, OfflineWorld world) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: world.container,
      child: const MaterialApp(
        home: OfflineLayer(
          child: Scaffold(body: Center(child: Text('the page'))),
        ),
      ),
    ),
  );
  await _settle(tester);
}

void main() {
  setUpAll(loadAppFonts);

  group('what the pill says', () {
    test('nothing, while all goes well', () async {
      final world = await startOfflineWorld();
      expect(world.container.read(offlinePillProvider), isNull);
    });

    test('offline with no change and no saved copy: nothing (there is nothing to lose)', () async {
      final world = await startOfflineWorld();
      await _goOffline(world);
      expect(world.container.read(serverReachabilityProvider).offline, isTrue);
      expect(world.container.read(offlinePillProvider), isNull);
    });

    test(
      'offline with a saved copy on the screen: showing saved data',
      () async {
        final world = await startOfflineWorld();
        // A page saved the copy (the repository does it for every answer).
        await world.preferences.setString(
          'offline.cache.playlists',
          '{"savedAt":"${DateTime.now().toIso8601String()}","data":[]}',
        );
        await _goOffline(world);

        final pill = world.container.read(offlinePillProvider)!;
        expect(pill.kind, OfflinePillKind.offline);
        expect(pill.lines.first, 'Offline · showing saved data');
      },
    );

    test('offline with changes that wait: how many', () async {
      final world = await startOfflineWorld();
      final queue = world.container.read(pendingQueueProvider.notifier);
      await queue.add(_change('a'));
      await _goOffline(world);
      // The app tried to send the change at the start, and could not.
      await pumpEventQueue(times: 40);
      expect(
        world.container.read(offlinePillProvider)!.lines.first,
        'Offline · 1 change waiting to sync',
      );

      await queue.add(_change('b'));
      await pumpEventQueue(times: 40);
      expect(
        world.container.read(offlinePillProvider)!.lines.first,
        'Offline · 2 changes waiting to sync',
      );
    });
  });

  group('the layer', () {
    testWidgets(
      'shows over the page when offline with a change waiting, and a tap tries again',
      (tester) async {
        final world = (await tester.runAsync(_worldOffline))!;
        await _openLayer(tester, world);

        expect(find.text('the page'), findsOneWidget);
        expect(find.text('Offline · 1 change waiting to sync'), findsOneWidget);
        expect(
          find.text('Tap to try again. Your changes are kept on this phone.'),
          findsOneWidget,
        );

        // The network is back: the tap asks the server, and the change goes out.
        world.network.down = false;
        await tester.tap(find.text('Offline · 1 change waiting to sync'));
        await _settle(tester);

        expect(world.backend.addedPlaylistTracks, hasLength(1));
        expect(find.text('Offline · 1 change waiting to sync'), findsNothing);
        // The report of what happened: a tap closes it.
        expect(find.text('Back online · 1 change synced'), findsOneWidget);
        await tester.tap(find.text('Back online · 1 change synced'));
        await tester.pump();
        expect(find.text('Back online · 1 change synced'), findsNothing);
      },
    );

    testWidgets('says which changes the server refused', (tester) async {
      final world = (await tester.runAsync(() async {
        final world = await startOfflineWorld();
        await world.container.read(loginCheckProvider.future);
        await world.container
            .read(pendingQueueProvider.notifier)
            .add(_change('a'));
        world.backend.addPlaylistTrackAnswer = (options) async =>
            jsonAnswer('{"error":"No right to edit."}', 403);
        await world.sync.run(refresh: true);
        return world;
      }))!;
      await _openLayer(tester, world);

      expect(find.text('Back online · 1 not applied'), findsOneWidget);
      expect(
        find.text(
          'Could not add “Blinding Lights” to “Late Night Coding Radio”: No right to edit.',
        ),
        findsOneWidget,
      );
    });

    testWidgets(
      'goes under the Reconnecting pill when a live link is lost too',
      (tester) async {
        final world = (await tester.runAsync(_worldOffline))!;
        await _openLayer(tester, world);
        final alone = tester.getTopLeft(find.byType(OfflinePill)).dy;

        world.container.read(linkHealthProvider).report(Object(), lost: true);
        await _settle(tester);

        expect(tester.getTopLeft(find.byType(OfflinePill)).dy, alone + 44);
      },
    );

    testWidgets(
      "is not drawn on the page Can't reach the server (it says it already)",
      (tester) async {
        final world = (await tester.runAsync(() async {
          final world = await startOfflineWorld();
          world.container.read(offlineSyncProvider);
          await world.container
              .read(pendingQueueProvider.notifier)
              .add(_change('a'));
          await _goOffline(world);
          // The check of the login at the start found no server.
          await world.container.read(loginCheckProvider.future);
          await pumpEventQueue(times: 40);
          return world;
        }))!;
        await _openLayer(tester, world);

        expect(
          world.container.read(loginStatusProvider),
          LoginStatus.unreachable,
        );
        expect(find.byType(OfflinePill), findsNothing);
      },
    );
  });

  testWidgets(
    'the pill itself: the sentences, one under the other, and the tap',
    (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: OfflinePill(
                kind: OfflinePillKind.problems,
                lines: const [
                  'Back online · 2 not applied',
                  'First problem',
                  'Second problem',
                ],
                onTap: () => taps++,
              ),
            ),
          ),
        ),
      );

      expect(find.text('Back online · 2 not applied'), findsOneWidget);
      expect(find.text('First problem'), findsOneWidget);
      expect(find.text('Second problem'), findsOneWidget);
      expect(
        tester.getSize(find.byType(OfflinePill)).width,
        lessThanOrEqualTo(OfflinePill.maxWidth),
      );
      await tester.tap(find.text('First problem'));
      expect(taps, 1);
    },
  );
}
